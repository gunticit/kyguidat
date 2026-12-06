'use client';

import { useEffect, useState } from 'react';
import { FiRefreshCw } from 'react-icons/fi';
import { walletApi } from '@/lib/api';

interface WalletTx {
    id: number;
    type: string;
    amount: string | number;
    balance_before: string | number;
    balance_after: string | number;
    description: string | null;
    note: string | null;
    created_at: string;
}

const TYPE_LABELS: Record<string, { label: string; color: string }> = {
    deposit: { label: 'Nạp tiền', color: '#22c55e' },
    admin_topup: { label: 'Admin cộng tiền', color: '#6366f1' },
    purchase: { label: 'Mua gói', color: '#ef4444' },
    refund: { label: 'Hoàn tiền gói', color: '#f59e0b' },
    withdraw: { label: 'Rút tiền', color: '#ef4444' },
};

export default function WalletLedgerCard() {
    const [rows, setRows] = useState<WalletTx[]>([]);
    const [balance, setBalance] = useState<number>(0);
    const [loading, setLoading] = useState(true);

    const load = async () => {
        try {
            setLoading(true);
            const res = await walletApi.getTransactions({ page: 1, per_page: 10 });
            if (res.data?.success) {
                setRows(res.data.data || []);
                setBalance(Number(res.data.wallet_balance || 0));
            }
        } catch (err) {
            console.error('Error loading wallet transactions:', err);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        load();
    }, []);

    return (
        <div className="card" style={{ marginTop: '16px' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '12px' }}>
                <div>
                    <h3 style={{ fontSize: '16px', fontWeight: 700, margin: 0 }}>Biến động số dư ví</h3>
                    <p style={{ fontSize: '12px', color: 'var(--text-light, #94a3b8)', margin: '4px 0 0' }}>
                        Số dư hiện tại: <strong style={{ color: '#22c55e' }}>{Math.floor(balance).toLocaleString('vi-VN')}đ</strong>
                    </p>
                </div>
                <button
                    type="button"
                    onClick={load}
                    disabled={loading}
                    style={{ background: 'none', border: 'none', color: 'inherit', cursor: 'pointer', padding: '6px' }}
                    title="Làm mới"
                >
                    <FiRefreshCw />
                </button>
            </div>

            {loading ? (
                <p style={{ fontSize: '13px', color: 'var(--text-light, #94a3b8)' }}>Đang tải...</p>
            ) : rows.length === 0 ? (
                <p style={{ fontSize: '13px', color: 'var(--text-light, #94a3b8)' }}>Chưa có biến động số dư</p>
            ) : (
                <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
                    {rows.map((tx) => {
                        const amount = Number(tx.amount);
                        const meta = TYPE_LABELS[tx.type] || { label: tx.type, color: '#94a3b8' };
                        return (
                            <div
                                key={tx.id}
                                style={{
                                    padding: '10px 12px',
                                    borderRadius: '8px',
                                    border: '1px solid var(--border, rgba(148,163,184,0.2))',
                                    fontSize: '13px',
                                }}
                            >
                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '8px' }}>
                                    <span style={{ fontWeight: 600, color: meta.color }}>{meta.label}</span>
                                    <strong style={{ color: amount >= 0 ? '#22c55e' : '#ef4444' }}>
                                        {amount >= 0 ? '+' : ''}
                                        {Math.floor(amount).toLocaleString('vi-VN')}đ
                                    </strong>
                                </div>
                                {tx.description && (
                                    <p style={{ margin: '4px 0 0', fontSize: '12px', color: 'var(--text-light, #94a3b8)' }}>
                                        {tx.description}
                                    </p>
                                )}
                                {tx.note && (
                                    <p style={{ margin: '2px 0 0', fontSize: '12px', color: '#94a3b8', fontStyle: 'italic' }}>
                                        Ghi chú: {tx.note}
                                    </p>
                                )}
                                <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: '6px', fontSize: '11px', color: '#94a3b8' }}>
                                    <span>
                                        Số dư: {Math.floor(Number(tx.balance_before)).toLocaleString('vi-VN')}đ →{' '}
                                        {Math.floor(Number(tx.balance_after)).toLocaleString('vi-VN')}đ
                                    </span>
                                    <span>{new Date(tx.created_at).toLocaleDateString('vi-VN')}</span>
                                </div>
                            </div>
                        );
                    })}
                </div>
            )}
        </div>
    );
}
