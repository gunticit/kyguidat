import { reactive } from 'vue'

export const popupState = reactive({
  open: false,
  mode: 'alert', // 'alert' | 'confirm'
  type: 'info',  // 'success' | 'error' | 'warning' | 'info'
  title: '',
  message: '',
  confirmText: 'Đóng',
  cancelText: 'Hủy',
  resolver: null,
})

const DEFAULT_TITLES = {
  success: 'Thành công',
  error: 'Có lỗi xảy ra',
  warning: 'Lưu ý',
  info: 'Thông báo',
}

export function showPopup(messageOrOpts, type = 'error') {
  const opts = typeof messageOrOpts === 'string'
    ? { message: messageOrOpts, type }
    : messageOrOpts

  const resolvedType = opts.type || 'info'
  return new Promise((resolve) => {
    popupState.mode = 'alert'
    popupState.type = resolvedType
    popupState.title = opts.title || DEFAULT_TITLES[resolvedType] || 'Thông báo'
    popupState.message = opts.message || ''
    popupState.confirmText = opts.confirmText || 'Đóng'
    popupState.resolver = resolve
    popupState.open = true
  })
}

export function showConfirm(messageOrOpts) {
  const opts = typeof messageOrOpts === 'string'
    ? { message: messageOrOpts }
    : messageOrOpts

  return new Promise((resolve) => {
    popupState.mode = 'confirm'
    popupState.type = opts.type || 'warning'
    popupState.title = opts.title || 'Xác nhận thao tác'
    popupState.message = opts.message || ''
    popupState.confirmText = opts.confirmText || 'Xác nhận'
    popupState.cancelText = opts.cancelText || 'Hủy'
    popupState.resolver = resolve
    popupState.open = true
  })
}

export function closePopup(result) {
  popupState.open = false
  if (popupState.resolver) {
    popupState.resolver(result)
    popupState.resolver = null
  }
}
