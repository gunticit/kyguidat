export type PopupType = 'success' | 'error' | 'warning' | 'info';

export interface PopupPayload {
    mode: 'alert' | 'confirm';
    type: PopupType;
    title: string;
    message: string;
    confirmText?: string;
    cancelText?: string;
    resolve: (result: boolean) => void;
}

type Listener = (payload: PopupPayload) => void;

const listeners = new Set<Listener>();

export function subscribePopup(listener: Listener): () => void {
    listeners.add(listener);
    return () => listeners.delete(listener);
}

export function showPopup(options: {
    type?: PopupType;
    title?: string;
    message: string;
    confirmText?: string;
}): Promise<boolean> {
    const type = options.type || 'info';
    const defaultTitles: Record<PopupType, string> = {
        success: 'Thành công',
        error: 'Có lỗi xảy ra',
        warning: 'Lưu ý',
        info: 'Thông báo',
    };

    return new Promise((resolve) => {
        if (listeners.size === 0) {
            resolve(true);
            return;
        }
        listeners.forEach((fn) =>
            fn({
                mode: 'alert',
                type,
                title: options.title || defaultTitles[type],
                message: options.message,
                confirmText: options.confirmText || 'Đóng',
                resolve,
            })
        );
    });
}

export function showConfirm(options: {
    type?: PopupType;
    title?: string;
    message: string;
    confirmText?: string;
    cancelText?: string;
}): Promise<boolean> {
    return new Promise((resolve) => {
        if (listeners.size === 0) {
            resolve(false);
            return;
        }
        listeners.forEach((fn) =>
            fn({
                mode: 'confirm',
                type: options.type || 'warning',
                title: options.title || 'Xác nhận thao tác',
                message: options.message,
                confirmText: options.confirmText || 'Xác nhận',
                cancelText: options.cancelText || 'Hủy',
                resolve,
            })
        );
    });
}
