'use client';

import { useEffect, useState } from 'react';
import { FiAlertCircle, FiAlertTriangle, FiCheckCircle, FiInfo, FiX } from 'react-icons/fi';
import { PopupPayload, PopupType, subscribePopup } from '@/lib/popup';

const TYPE_STYLES: Record<PopupType, { bg: string; color: string; btnBg: string }> = {
    success: {
        bg: 'rgba(34, 197, 94, 0.14)',
        color: '#22c55e',
        btnBg: 'linear-gradient(135deg, #22c55e, #16a34a)',
    },
    error: {
        bg: 'rgba(239, 68, 68, 0.14)',
        color: '#ef4444',
        btnBg: 'linear-gradient(135deg, #ef4444, #dc2626)',
    },
    warning: {
        bg: 'rgba(245, 158, 11, 0.14)',
        color: '#f59e0b',
        btnBg: 'linear-gradient(135deg, #22c55e, #16a34a)',
    },
    info: {
        bg: 'rgba(59, 130, 246, 0.14)',
        color: '#3b82f6',
        btnBg: 'linear-gradient(135deg, #22c55e, #16a34a)',
    },
};

function PopupIcon({ type, color }: { type: PopupType; color: string }) {
    switch (type) {
        case 'success':
            return <FiCheckCircle size={30} color={color} />;
        case 'error':
            return <FiAlertCircle size={30} color={color} />;
        case 'warning':
            return <FiAlertTriangle size={30} color={color} />;
        default:
            return <FiInfo size={30} color={color} />;
    }
}

export default function PopupDialog() {
    const [queue, setQueue] = useState<PopupPayload[]>([]);
    const current = queue[0] ?? null;

    useEffect(() => {
        return subscribePopup((payload) => {
            setQueue((prev) => [...prev, payload]);
        });
    }, []);

    useEffect(() => {
        if (!current) return;
        const onKeyDown = (e: KeyboardEvent) => {
            if (e.key === 'Escape') {
                closeCurrent(false);
            }
        };
        window.addEventListener('keydown', onKeyDown);
        return () => window.removeEventListener('keydown', onKeyDown);
    });

    const closeCurrent = (result: boolean) => {
        if (!current) return;
        current.resolve(result);
        setQueue((prev) => prev.slice(1));
    };

    if (!current) return null;
    const style = TYPE_STYLES[current.type];

    return (
        <div
            onClick={() => closeCurrent(false)}
            style={{
                position: 'fixed',
                inset: 0,
                backgroundColor: 'rgba(2, 6, 23, 0.72)',
                backdropFilter: 'blur(6px)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                zIndex: 99999,
                padding: '16px',
            }}
        >
            <div
                onClick={(e) => e.stopPropagation()}
                role="dialog"
                aria-modal="true"
                style={{
                    width: '100%',
                    maxWidth: '420px',
                    borderRadius: '18px',
                    background: 'var(--card-bg, #162032)',
                    border: '1px solid var(--border, rgba(148, 163, 184, 0.22))',
                    boxShadow: '0 24px 64px rgba(0, 0, 0, 0.48)',
                    padding: '28px 24px 22px',
                    position: 'relative',
                    color: 'var(--text, #f8fafc)',
                }}
            >
                <button
                    type="button"
                    aria-label="Đóng"
                    onClick={() => closeCurrent(false)}
                    style={{
                        position: 'absolute',
                        top: '14px',
                        right: '14px',
                        background: 'transparent',
                        border: 'none',
                        color: 'var(--text-light, #94a3b8)',
                        cursor: 'pointer',
                        padding: '6px',
                        borderRadius: '8px',
                    }}
                >
                    <FiX size={18} />
                </button>

                <div style={{ textAlign: 'center' }}>
                    <div
                        style={{
                            width: '60px',
                            height: '60px',
                            borderRadius: '50%',
                            background: style.bg,
                            display: 'flex',
                            alignItems: 'center',
                            justifyContent: 'center',
                            margin: '0 auto 16px',
                        }}
                    >
                        <PopupIcon type={current.type} color={style.color} />
                    </div>

                    <h3
                        style={{
                            fontSize: '18px',
                            fontWeight: 700,
                            margin: '0 0 8px',
                            color: 'var(--text, #f8fafc)',
                        }}
                    >
                        {current.title}
                    </h3>
                    <p
                        style={{
                            fontSize: '14px',
                            lineHeight: 1.55,
                            margin: '0 0 22px',
                            color: 'var(--text-light, #94a3b8)',
                            whiteSpace: 'pre-line',
                        }}
                    >
                        {current.message}
                    </p>
                </div>

                <div style={{ display: 'flex', gap: '10px' }}>
                    {current.mode === 'confirm' && (
                        <button
                            type="button"
                            onClick={() => closeCurrent(false)}
                            style={{
                                flex: 1,
                                padding: '11px 16px',
                                borderRadius: '10px',
                                border: '1px solid var(--border, #334155)',
                                background: 'transparent',
                                color: 'var(--text-light, #94a3b8)',
                                fontWeight: 600,
                                fontSize: '14px',
                                cursor: 'pointer',
                            }}
                        >
                            {current.cancelText || 'Hủy'}
                        </button>
                    )}
                    <button
                        type="button"
                        onClick={() => closeCurrent(true)}
                        style={{
                            flex: 1,
                            padding: '11px 16px',
                            borderRadius: '10px',
                            border: 'none',
                            background: style.btnBg,
                            color: '#ffffff',
                            fontWeight: 600,
                            fontSize: '14px',
                            cursor: 'pointer',
                        }}
                    >
                        {current.confirmText || 'Đóng'}
                    </button>
                </div>
            </div>
        </div>
    );
}
