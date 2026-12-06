'use client';

import { useState, useEffect } from 'react';
import Link from 'next/link';
import { FiPlus, FiSearch, FiFilter, FiEye, FiEdit, FiTrash2, FiX, FiRefreshCw, FiDollarSign, FiClock, FiLock, FiCheck, FiXCircle } from 'react-icons/fi';
import { consignmentApi, adminConsignmentApi, postingPackageApi } from '@/lib/api';
import { formatCurrency } from '@/lib/formatCurrency';
import { showPopup, showConfirm } from '@/lib/popup';
import styles from './consignments.module.css';

interface Consignment {
    id: number;
    code: string;
    title: string;
    description?: string;
    address: string;
    google_map_link?: string;
    price: number;
    min_price?: number;
    seller_phone: string;
    status: string;
    reject_reason?: string;
    created_at: string;
    published_at?: string;
    deactivated_at?: string;
    auto_deactivated?: boolean;
    expires_at?: string | null;
    images?: string[];
    description_files?: string[];
    note_to_admin?: string;
}

interface PaginationData {
    current_page: number;
    last_page: number;
    per_page: number;
    total: number;
}

const statusOptions = [
    { value: '', label: 'Tất cả' },
    { value: 'pending', label: 'Chờ duyệt' },
    { value: 'approved', label: 'Đã duyệt' },
    { value: 'rejected', label: 'Từ chối' },
    { value: 'selling', label: 'Đang bán' },
    { value: 'sold', label: 'Đã bán' },
    { value: 'cancelled', label: 'Đã hủy' },
    { value: 'deactivated', label: 'Đã tắt tự động' },
];

const getStatusBadge = (status: string) => {
    const statusMap: Record<string, { label: string; class: string }> = {
        pending: { label: 'Chờ duyệt', class: 'badge-pending' },
        approved: { label: 'Đã duyệt', class: 'badge-info' },
        rejected: { label: 'Từ chối', class: 'badge-error' },
        selling: { label: 'Đang bán', class: 'badge-success' },
        sold: { label: 'Đã bán', class: 'badge-success' },
        cancelled: { label: 'Đã hủy', class: 'badge-error' },
        deactivated: { label: 'Đã tắt', class: 'badge-warning' },
    };
    return statusMap[status] || { label: status, class: 'badge-info' };
};

const formatDate = (dateString: string): string => {
    return new Date(dateString).toLocaleDateString('vi-VN');
};

/** Days remaining before auto-deactivation. Reads `expires_at` from API; falls back to published_at + 30d for legacy rows. */
const getDaysRemaining = (item: Consignment): number | null => {
    if (!['approved', 'selling'].includes(item.status)) return null;
    let expireMs: number | null = null;
    if (item.expires_at) {
        expireMs = new Date(item.expires_at).getTime();
    } else if (item.published_at) {
        expireMs = new Date(item.published_at).getTime() + 30 * 24 * 60 * 60 * 1000;
    }
    if (expireMs === null || isNaN(expireMs)) return null;
    return Math.ceil((expireMs - Date.now()) / (1000 * 60 * 60 * 24));
};

/** Whether the listing has passed its expires_at (real-time check, not waiting for scheduler). */
const isExpired = (item: Consignment): boolean =>
    !!item.expires_at && new Date(item.expires_at).getTime() <= Date.now();

/** Effective status: expired approved/selling appears as 'deactivated' even before scheduler flips DB. */
const displayStatus = (item: Consignment): string => {
    if (['approved', 'selling'].includes(item.status) && isExpired(item)) return 'deactivated';
    return item.status;
};

export default function ConsignmentsPage() {
    const [consignments, setConsignments] = useState<Consignment[]>([]);
    const [pagination, setPagination] = useState<PaginationData | null>(null);
    const [loading, setLoading] = useState(true);
    const [search, setSearch] = useState('');
    const [statusFilter, setStatusFilter] = useState('');
    const [currentPage, setCurrentPage] = useState(1);
    const [deleteConfirm, setDeleteConfirm] = useState<number | null>(null);
    const [deleting, setDeleting] = useState(false);
    const [reactivating, setReactivating] = useState<number | null>(null);
    const [hasActivePackage, setHasActivePackage] = useState<boolean>(false);
    // Price update modal state
    const [priceModal, setPriceModal] = useState<{ id: number; currentPrice: number } | null>(null);
    const [newPrice, setNewPrice] = useState('');
    const [updatingPrice, setUpdatingPrice] = useState(false);
    // Staff role detection
    const [isStaff, setIsStaff] = useState(false);
    const [approving, setApproving] = useState<number | null>(null);
    const [rejectModal, setRejectModal] = useState<number | null>(null);
    const [rejectReason, setRejectReason] = useState('');
    const [rejecting, setRejecting] = useState(false);

    // Detect staff role from localStorage
    useEffect(() => {
        try {
            const storedUser = localStorage.getItem('user');
            if (storedUser) {
                const userData = JSON.parse(storedUser);
                const roles = userData.roles?.map((r: { name: string }) => r.name) || [];
                setIsStaff(roles.includes('admin') || roles.includes('auditor'));
            }
        } catch { /* ignore */ }
    }, []);

    useEffect(() => {
        loadConsignments();
    }, [statusFilter, currentPage, isStaff]);

    // Active-package flag: drives whether to expose the reactivate button.
    useEffect(() => {
        postingPackageApi.getMyPackages()
            .then(res => setHasActivePackage(!!res.data?.data?.has_active_package))
            .catch(() => setHasActivePackage(false));
    }, []);

    // Debounce search
    useEffect(() => {
        const timer = setTimeout(() => {
            setCurrentPage(1);
            loadConsignments();
        }, 500);
        return () => clearTimeout(timer);
    }, [search]);

    const loadConsignments = async () => {
        try {
            setLoading(true);

            // Staff uses admin API (sees ALL consignments), regular users see own
            const response = isStaff
                ? await adminConsignmentApi.getList({
                    status: statusFilter || undefined,
                    search: search || undefined,
                    page: currentPage,
                    per_page: 15,
                })
                : await consignmentApi.getList({
                    status: statusFilter || undefined,
                    search: search || undefined,
                    page: currentPage,
                });

            const resData = response.data;

            if (resData.success) {
                const items = resData.data?.data || resData.data;
                setConsignments(Array.isArray(items) ? items : []);
                const meta = resData.meta || resData.data?.meta;
                if (meta) {
                    setPagination(meta);
                } else if (resData.data?.current_page) {
                    setPagination({
                        current_page: resData.data.current_page,
                        last_page: resData.data.last_page,
                        per_page: resData.data.per_page,
                        total: resData.data.total,
                    });
                }
            } else if (Array.isArray(resData.data)) {
                setConsignments(resData.data);
                if (resData.total) {
                    setPagination({
                        current_page: resData.page || currentPage,
                        last_page: Math.ceil(resData.total / (resData.limit || 15)),
                        per_page: resData.limit || 15,
                        total: resData.total,
                    });
                }
            } else if (Array.isArray(resData)) {
                setConsignments(resData);
            }
        } catch (error) {
            console.error('Error loading consignments:', error);
        } finally {
            setLoading(false);
        }
    };

    const handleDelete = async (id: number) => {
        try {
            setDeleting(true);
            await consignmentApi.delete(id);
            setDeleteConfirm(null);
            loadConsignments();
        } catch (error) {
            console.error('Error deleting consignment:', error);
            showPopup({ type: 'error', message: 'Không thể xóa ký gửi này' });
        } finally {
            setDeleting(false);
        }
    };

    const handleReactivate = async (id: number) => {
        try {
            setReactivating(id);
            const response = await consignmentApi.reactivate(id);
            if (response.data.success) {
                loadConsignments();
            } else {
                showPopup({ type: 'error', message: response.data.message || 'Không thể mở lại' });
            }
        } catch (error) {
            console.error('Error reactivating:', error);
            showPopup({ type: 'error', message: 'Có lỗi xảy ra khi mở lại sản phẩm' });
        } finally {
            setReactivating(null);
        }
    };

    const handleUpdatePrice = async () => {
        if (!priceModal || !newPrice) return;
        try {
            setUpdatingPrice(true);
            const response = await consignmentApi.updatePrice(priceModal.id, parseFloat(newPrice));
            if (response.data.success) {
                setPriceModal(null);
                setNewPrice('');
                loadConsignments();
            } else {
                showPopup({ type: 'error', message: response.data.message || 'Không thể cập nhật giá' });
            }
        } catch (error) {
            console.error('Error updating price:', error);
            showPopup({ type: 'error', message: 'Có lỗi xảy ra khi cập nhật giá' });
        } finally {
            setUpdatingPrice(false);
        }
    };

    const openPriceModal = (item: Consignment) => {
        setPriceModal({ id: item.id, currentPrice: item.price });
        setNewPrice(String(item.price));
    };

    // Staff actions: approve & reject
    const handleApprove = async (id: number) => {
        if (!(await showConfirm({ title: 'Duyệt bài đăng', message: 'Xác nhận duyệt bài đăng này?', type: 'info', confirmText: 'Duyệt bài' }))) return;
        try {
            setApproving(id);
            const res = await adminConsignmentApi.approve(id);
            if (res.data.success) {
                loadConsignments();
            } else {
                showPopup({ type: 'error', message: res.data.message || 'Không thể duyệt' });
            }
        } catch (error) {
            console.error('Approve error:', error);
            showPopup({ type: 'error', message: 'Có lỗi xảy ra khi duyệt bài' });
        } finally {
            setApproving(null);
        }
    };

    const handleReject = async () => {
        if (!rejectModal) return;
        try {
            setRejecting(true);
            const res = await adminConsignmentApi.reject(rejectModal, rejectReason);
            if (res.data.success) {
                setRejectModal(null);
                setRejectReason('');
                loadConsignments();
            } else {
                showPopup({ type: 'error', message: res.data.message || 'Không thể từ chối' });
            }
        } catch (error) {
            console.error('Reject error:', error);
            showPopup({ type: 'error', message: 'Có lỗi xảy ra khi từ chối bài' });
        } finally {
            setRejecting(false);
        }
    };

    const handleStaffReactivate = async (id: number) => {
        if (!(await showConfirm({ title: 'Bật lại bài đăng', message: 'Bật lại bài đăng này (30 ngày)?', type: 'info', confirmText: 'Bật lại' }))) return;
        try {
            setReactivating(id);
            const res = await adminConsignmentApi.resetCountdown(id, 30);
            if (res.data.success) {
                loadConsignments();
            } else {
                showPopup({ type: 'error', message: res.data.message || 'Không thể bật lại' });
            }
        } catch (error) {
            console.error('Reactivate error:', error);
            showPopup({ type: 'error', message: 'Có lỗi xảy ra' });
        } finally {
            setReactivating(null);
        }
    };

    if (loading && consignments.length === 0) {
        return (
            <div className={styles.loading}>
                <div className={styles.spinner}></div>
                <p>Đang tải dữ liệu...</p>
            </div>
        );
    }

    return (
        <div>
            <div className={styles.header}>
                <div>
                    <h1 className={styles.pageTitle}>{isStaff ? 'Duyệt bài ký gửi' : 'Ký gửi'}</h1>
                    <p className={styles.pageSubtitle}>{isStaff ? 'Duyệt, từ chối và quản lý bài đăng' : 'Quản lý các yêu cầu ký gửi của bạn'}</p>
                </div>
                <Link href="/dashboard/consignments/new" className="btn btn-primary">
                    <FiPlus /> Tạo mới
                </Link>
            </div>

            {/* Filters */}
            <div className={styles.filters}>
                <div className={styles.searchBox}>
                    <FiSearch className={styles.searchIcon} />
                    <input
                        type="text"
                        className="input"
                        placeholder="Tìm kiếm theo mã hoặc tên..."
                        value={search}
                        onChange={(e) => setSearch(e.target.value)}
                        style={{ paddingLeft: '44px' }}
                    />
                </div>
                <div className={styles.filterSelect}>
                    <FiFilter className={styles.filterIcon} />
                    <select
                        className="input"
                        value={statusFilter}
                        onChange={(e) => {
                            setStatusFilter(e.target.value);
                            setCurrentPage(1);
                        }}
                        style={{ paddingLeft: '44px' }}
                    >
                        {statusOptions.map(opt => (
                            <option key={opt.value} value={opt.value}>{opt.label}</option>
                        ))}
                    </select>
                </div>
            </div>

            {/* Table */}
            <div className={styles.tableWrapper}>
                {consignments.length === 0 ? (
                    <div className={styles.emptyState}>
                        <p>Chưa có yêu cầu ký gửi nào</p>
                        <Link href="/dashboard/consignments/new" className="btn btn-primary">
                            <FiPlus /> Tạo ký gửi đầu tiên
                        </Link>
                    </div>
                ) : (
                    <table className={styles.table}>
                        <thead>
                            <tr>
                                <th>Mã</th>
                                <th>Tiêu đề</th>
                                <th>Địa chỉ</th>
                                <th>Giá</th>
                                <th>Trạng thái</th>
                                <th>Ngày tạo</th>
                                <th>Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            {consignments.map((item) => {
                                const effective = displayStatus(item);
                                const status = getStatusBadge(effective);
                                const daysRemaining = isExpired(item) ? null : getDaysRemaining(item);
                                // "Đã tắt" về mặt UX: cả deactivated thật và approved/selling đã quá hạn.
                                const isInactive = effective === 'deactivated';
                                const canEditPending = item.status === 'pending';
                                const canUpdatePrice = ['approved', 'selling'].includes(item.status) && !isInactive;
                                const canReactivate = isInactive && hasActivePackage;
                                return (
                                    <tr key={item.id}>
                                        <td className={styles.code}>{item.code}</td>
                                        <td className={styles.titleCell}>{item.title}</td>
                                        <td className={styles.addressCell}>{item.address}</td>
                                        <td className={styles.priceCell}>{formatCurrency(item.price, { showBillion: true })}</td>
                                        <td>
                                            <div className={styles.statusCell}>
                                                <span className={`badge ${status.class}`}>{status.label}</span>
                                                {item.status === 'rejected' && item.reject_reason && (
                                                    <div className={styles.statusHint} style={{ color: '#ef4444' }}>
                                                        Lý do: {item.reject_reason}
                                                    </div>
                                                )}
                                                {daysRemaining !== null && (
                                                    <div className={styles.statusHint} style={{ color: daysRemaining <= 7 ? '#ef4444' : '#f59e0b' }}>
                                                        <FiClock size={11} />
                                                        {daysRemaining > 0 ? `Còn ${daysRemaining} ngày` : 'Sắp bị tắt'}
                                                    </div>
                                                )}
                                                {isInactive && (
                                                    <div className={styles.statusHint} style={{ color: '#f59e0b' }}>
                                                        {hasActivePackage ? 'Có thể bật lại' : 'Cần mua gói để bật lại'}
                                                    </div>
                                                )}
                                            </div>
                                        </td>
                                        <td>{formatDate(item.created_at)}</td>
                                        <td>
                                            <div className={styles.actions}>
                                                <Link
                                                    href={`/dashboard/consignments/${item.id}`}
                                                    className={styles.actionBtn}
                                                    title="Xem chi tiết"
                                                >
                                                    <FiEye />
                                                </Link>
                                                {canEditPending && (
                                                    <Link
                                                        href={`/dashboard/consignments/${item.id}/edit`}
                                                        className={styles.actionBtn}
                                                        title="Chỉnh sửa"
                                                    >
                                                        <FiEdit />
                                                    </Link>
                                                )}
                                                {canUpdatePrice && (
                                                    <button
                                                        className={`${styles.actionBtn} ${styles.priceBtn}`}
                                                        title="Cập nhật giá"
                                                        onClick={() => openPriceModal(item)}
                                                    >
                                                        <FiDollarSign />
                                                    </button>
                                                )}
                                                {/* Staff: Approve/Reject buttons */}
                                                {isStaff && item.status === 'pending' && (
                                                    <>
                                                        <button
                                                            className={`${styles.actionBtn} ${styles.approveBtn}`}
                                                            title="Duyệt bài"
                                                            onClick={() => handleApprove(item.id)}
                                                            disabled={approving === item.id}
                                                        >
                                                            <FiCheck />
                                                        </button>
                                                        <button
                                                            className={`${styles.actionBtn} ${styles.rejectBtn}`}
                                                            title="Từ chối"
                                                            onClick={() => { setRejectModal(item.id); setRejectReason(''); }}
                                                        >
                                                            <FiXCircle />
                                                        </button>
                                                    </>
                                                )}
                                                {/* Staff: Reactivate deactivated */}
                                                {isStaff && isInactive && (
                                                    <button
                                                        className={`${styles.actionBtn} ${styles.reactivateBtn}`}
                                                        title="Bật lại bài (30 ngày)"
                                                        onClick={() => handleStaffReactivate(item.id)}
                                                        disabled={reactivating === item.id}
                                                    >
                                                        <FiRefreshCw className={reactivating === item.id ? styles.spinning : ''} />
                                                    </button>
                                                )}
                                                {/* User: Reactivate */}
                                                {!isStaff && canReactivate && (
                                                    <button
                                                        className={`${styles.actionBtn} ${styles.reactivateBtn}`}
                                                        title="Bật lại bài (theo hạn gói hiện tại)"
                                                        onClick={() => handleReactivate(item.id)}
                                                        disabled={reactivating === item.id}
                                                    >
                                                        <FiRefreshCw className={reactivating === item.id ? styles.spinning : ''} />
                                                    </button>
                                                )}
                                                {!isStaff && isInactive && !hasActivePackage && (
                                                    <span
                                                        className={`${styles.actionBtn} ${styles.lockBtn}`}
                                                        title="Cần gói đăng bài còn hạn để bật lại"
                                                    >
                                                        <FiLock />
                                                    </span>
                                                )}
                                                {(canEditPending || canUpdatePrice || isInactive) && (
                                                    <button
                                                        className={`${styles.actionBtn} ${styles.deleteBtn}`}
                                                        title="Xóa bài"
                                                        onClick={() => setDeleteConfirm(item.id)}
                                                    >
                                                        <FiTrash2 />
                                                    </button>
                                                )}
                                            </div>
                                        </td>
                                    </tr>
                                );
                            })}
                        </tbody>
                    </table>
                )}
            </div>

            {/* Pagination */}
            {pagination && pagination.last_page > 1 && (
                <div className={styles.pagination}>
                    <button
                        className="btn btn-secondary"
                        disabled={currentPage === 1}
                        onClick={() => setCurrentPage(p => p - 1)}
                    >
                        Trước
                    </button>
                    <span className={styles.pageInfo}>
                        Trang {pagination.current_page} / {pagination.last_page}
                    </span>
                    <button
                        className="btn btn-secondary"
                        disabled={currentPage === pagination.last_page}
                        onClick={() => setCurrentPage(p => p + 1)}
                    >
                        Sau
                    </button>
                </div>
            )}

            {/* Delete Confirmation Modal */}
            {deleteConfirm && (
                <div className={styles.modalOverlay} onClick={() => setDeleteConfirm(null)}>
                    <div className={styles.modal} onClick={e => e.stopPropagation()}>
                        <button className={styles.modalClose} onClick={() => setDeleteConfirm(null)}>
                            <FiX />
                        </button>
                        <h3>Xác nhận xóa</h3>
                        <p>Bạn có chắc chắn muốn xóa bài đăng này không? Hành động này không thể hoàn tác.</p>
                        <div className={styles.modalActions}>
                            <button
                                className="btn btn-secondary"
                                onClick={() => setDeleteConfirm(null)}
                            >
                                Hủy
                            </button>
                            <button
                                className="btn btn-danger"
                                onClick={() => handleDelete(deleteConfirm)}
                                disabled={deleting}
                            >
                                {deleting ? 'Đang xóa...' : 'Xóa'}
                            </button>
                        </div>
                    </div>
                </div>
            )}

            {/* Price Update Modal */}
            {priceModal && (
                <div className={styles.modalOverlay} onClick={() => setPriceModal(null)}>
                    <div className={styles.modal} onClick={e => e.stopPropagation()}>
                        <button className={styles.modalClose} onClick={() => setPriceModal(null)}>
                            <FiX />
                        </button>
                        <h3>Cập nhật giá</h3>
                        <p style={{ color: '#94a3b8', marginBottom: '16px' }}>
                            Giá hiện tại: <strong>{formatCurrency(priceModal.currentPrice, { showBillion: true })}</strong>
                        </p>
                        <div style={{ marginBottom: '16px' }}>
                            <label style={{ display: 'block', marginBottom: '8px', fontWeight: 500 }}>Giá mới (VNĐ)</label>
                            <input
                                type="number"
                                className="input"
                                value={newPrice}
                                onChange={(e) => setNewPrice(e.target.value)}
                                placeholder="Nhập giá mới..."
                                min="0"
                                step="1000000"
                                autoFocus
                            />
                        </div>
                        <div className={styles.modalActions}>
                            <button
                                className="btn btn-secondary"
                                onClick={() => setPriceModal(null)}
                            >
                                Hủy
                            </button>
                            <button
                                className="btn btn-primary"
                                onClick={handleUpdatePrice}
                                disabled={updatingPrice || !newPrice || parseFloat(newPrice) <= 0}
                            >
                                {updatingPrice ? 'Đang cập nhật...' : 'Cập nhật giá'}
                            </button>
                        </div>
                    </div>
                </div>
            )}

            {/* Reject Reason Modal */}
            {rejectModal && (
                <div className={styles.modalOverlay} onClick={() => setRejectModal(null)}>
                    <div className={styles.modal} onClick={e => e.stopPropagation()}>
                        <button className={styles.modalClose} onClick={() => setRejectModal(null)}>
                            <FiX />
                        </button>
                        <h3>Từ chối bài đăng</h3>
                        <div style={{ marginBottom: '16px' }}>
                            <label style={{ display: 'block', marginBottom: '8px', fontWeight: 500 }}>Lý do từ chối</label>
                            <textarea
                                className="input"
                                value={rejectReason}
                                onChange={(e) => setRejectReason(e.target.value)}
                                placeholder="Nhập lý do từ chối (không bắt buộc)..."
                                rows={3}
                                autoFocus
                                style={{ resize: 'vertical' }}
                            />
                        </div>
                        <div className={styles.modalActions}>
                            <button
                                className="btn btn-secondary"
                                onClick={() => setRejectModal(null)}
                            >
                                Hủy
                            </button>
                            <button
                                className="btn btn-danger"
                                onClick={handleReject}
                                disabled={rejecting}
                            >
                                {rejecting ? 'Đang xử lý...' : 'Từ chối'}
                            </button>
                        </div>
                    </div>
                </div>
            )}
        </div>
    );
}
