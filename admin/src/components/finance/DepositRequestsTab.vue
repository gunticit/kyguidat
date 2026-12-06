<template>
  <div>
    <!-- Summary -->
    <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-5">
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-amber-500">
        <p class="text-sm text-gray-500">Yêu cầu chờ duyệt</p>
        <p class="text-2xl font-bold text-amber-600">{{ summary.pending_count || 0 }}</p>
      </div>
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-green-500">
        <p class="text-sm text-gray-500">Tổng đã nạp thành công</p>
        <p class="text-2xl font-bold text-green-600">{{ formatCurrency(summary.completed_total) }}</p>
      </div>
    </div>

    <!-- Filters -->
    <div class="bg-white rounded-lg shadow-sm p-4 mb-5 flex flex-wrap gap-3">
      <input v-model="filters.search" @input="debouncedLoad" type="text"
             placeholder="Tìm mã GD, tên, email, SĐT, ghi chú..."
             class="flex-1 min-w-[220px] px-3 py-2 border rounded-lg text-sm" />
      <select v-model="filters.status" @change="fetchPayments(1)" class="px-3 py-2 border rounded-lg text-sm">
        <option value="">Tất cả trạng thái</option>
        <option value="pending">Chờ duyệt</option>
        <option value="completed">Thành công</option>
        <option value="failed">Từ chối / Thất bại</option>
        <option value="cancelled">Đã hủy</option>
      </select>
      <select v-model="filters.method" @change="fetchPayments(1)" class="px-3 py-2 border rounded-lg text-sm">
        <option value="">Tất cả phương thức</option>
        <option value="bank_transfer">Chuyển khoản thủ công</option>
        <option value="sepay">VietQR (Sepay)</option>
        <option value="admin_manual">Admin cộng tay</option>
        <option value="vnpay">VNPay</option>
        <option value="momo">Momo</option>
      </select>
    </div>

    <!-- Table -->
    <div class="bg-white rounded-lg shadow-sm overflow-x-auto">
      <table class="w-full text-sm">
        <thead class="bg-gray-50 text-left text-xs text-gray-500 uppercase">
          <tr>
            <th class="px-4 py-3">Mã GD</th>
            <th class="px-4 py-3">Khách hàng</th>
            <th class="px-4 py-3">Phương thức</th>
            <th class="px-4 py-3">Số tiền</th>
            <th class="px-4 py-3">Trạng thái</th>
            <th class="px-4 py-3">Xử lý / Ghi chú</th>
            <th class="px-4 py-3">Thời gian</th>
            <th class="px-4 py-3 text-right">Thao tác</th>
          </tr>
        </thead>
        <tbody class="divide-y">
          <tr v-if="loading"><td colspan="8" class="px-4 py-8 text-center text-gray-400">Đang tải...</td></tr>
          <tr v-else-if="payments.length === 0"><td colspan="8" class="px-4 py-8 text-center text-gray-400">Không có giao dịch</td></tr>
          <tr v-else v-for="p in payments" :key="p.id" class="hover:bg-gray-50">
            <td class="px-4 py-3 font-mono text-xs">{{ p.transaction_id }}</td>
            <td class="px-4 py-3">
              <div class="font-medium text-gray-900">{{ p.user?.name || 'N/A' }}</div>
              <div class="text-xs text-gray-500">{{ p.user?.phone || p.user?.email }}</div>
            </td>
            <td class="px-4 py-3">{{ methodLabel(p.method) }}</td>
            <td class="px-4 py-3 font-semibold text-gray-900">{{ formatCurrency(p.amount) }}</td>
            <td class="px-4 py-3">
              <span :class="statusClass(p.status)" class="px-2 py-1 rounded-full text-xs font-medium">{{ statusLabel(p.status) }}</span>
            </td>
            <td class="px-4 py-3 text-xs text-gray-600 max-w-[220px]">
              <div v-if="p.processed_by?.name">Bởi: <strong>{{ p.processed_by.name }}</strong></div>
              <div v-if="p.admin_note" class="truncate" :title="p.admin_note">{{ p.admin_note }}</div>
              <span v-if="!p.processed_by && !p.admin_note" class="text-gray-400">—</span>
            </td>
            <td class="px-4 py-3 text-xs text-gray-500">{{ formatDateTime(p.created_at) }}</td>
            <td class="px-4 py-3 text-right whitespace-nowrap">
              <template v-if="p.status === 'pending'">
                <button @click="openAction(p, 'approve')" class="px-2.5 py-1 bg-green-600 text-white rounded text-xs hover:bg-green-700 mr-1.5">Duyệt</button>
                <button @click="openAction(p, 'reject')" class="px-2.5 py-1 bg-red-600 text-white rounded text-xs hover:bg-red-700">Từ chối</button>
              </template>
              <span v-else class="text-xs text-gray-400">Đã xử lý</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Pagination -->
    <div v-if="meta.last_page > 1" class="flex justify-center gap-2 mt-4">
      <button @click="fetchPayments(meta.current_page - 1)" :disabled="meta.current_page <= 1" class="px-3 py-1 border rounded disabled:opacity-50 text-sm">← Trước</button>
      <span class="px-3 py-1 text-sm text-gray-600">{{ meta.current_page }} / {{ meta.last_page }}</span>
      <button @click="fetchPayments(meta.current_page + 1)" :disabled="meta.current_page >= meta.last_page" class="px-3 py-1 border rounded disabled:opacity-50 text-sm">Sau →</button>
    </div>

    <!-- Approve/Reject Modal -->
    <div v-if="actionModal.open" class="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
      <div class="bg-white rounded-xl shadow-xl w-full max-w-md p-6">
        <h3 class="text-lg font-bold mb-2">
          {{ actionModal.type === 'approve' ? 'Xác nhận duyệt nạp tiền' : 'Từ chối yêu cầu nạp tiền' }}
        </h3>
        <p class="text-sm text-gray-600 mb-4">
          Khách hàng: <strong>{{ actionModal.payment?.user?.name }}</strong> — Số tiền:
          <strong class="text-green-700">{{ formatCurrency(actionModal.payment?.amount) }}</strong>
        </p>
        <div class="mb-4">
          <label class="block text-sm font-medium text-gray-700 mb-1">
            {{ actionModal.type === 'approve' ? 'Ghi chú đối soát (tùy chọn)' : 'Lý do từ chối *' }}
          </label>
          <textarea v-model="actionModal.note" rows="3" class="w-full px-3 py-2 border rounded-lg text-sm"
                    :placeholder="actionModal.type === 'approve' ? 'VD: Đã nhận CK BIDV lúc 14:30' : 'VD: Chưa nhận được tiền chuyển khoản'"></textarea>
        </div>
        <p v-if="actionModal.error" class="text-red-600 text-xs mb-3">{{ actionModal.error }}</p>
        <div class="flex justify-end gap-2">
          <button @click="actionModal.open = false" class="px-4 py-2 border rounded-lg text-sm">Hủy</button>
          <button @click="submitAction" :disabled="actionModal.saving"
                  :class="actionModal.type === 'approve' ? 'bg-green-600 hover:bg-green-700' : 'bg-red-600 hover:bg-red-700'"
                  class="px-4 py-2 text-white rounded-lg text-sm disabled:opacity-50">
            {{ actionModal.saving ? 'Đang xử lý...' : (actionModal.type === 'approve' ? 'Xác nhận duyệt' : 'Xác nhận từ chối') }}
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { adminApi } from '@/services/api'

const payments = ref([])
const summary = ref({ pending_count: 0, completed_total: 0 })
const meta = ref({ current_page: 1, last_page: 1, total: 0 })
const loading = ref(false)
const filters = ref({ search: '', status: '', method: '' })
const actionModal = ref({ open: false, type: 'approve', payment: null, note: '', saving: false, error: '' })
let timer = null

const formatCurrency = (v) => new Intl.NumberFormat('vi-VN').format(Number(v || 0)) + ' đ'
const formatDateTime = (d) => d ? new Date(d).toLocaleString('vi-VN') : ''
const methodLabel = (m) => ({
  bank_transfer: 'Chuyển khoản thủ công',
  sepay: 'VietQR (Sepay)',
  admin_manual: 'Admin cộng tay',
  vnpay: 'VNPay',
  momo: 'Momo',
}[m] || m)
const statusLabel = (s) => ({ pending: 'Chờ duyệt', completed: 'Thành công', failed: 'Từ chối / Lỗi', cancelled: 'Đã hủy' }[s] || s)
const statusClass = (s) => ({
  pending: 'bg-amber-100 text-amber-800',
  completed: 'bg-green-100 text-green-800',
  failed: 'bg-red-100 text-red-800',
  cancelled: 'bg-gray-100 text-gray-600',
}[s] || 'bg-gray-100 text-gray-600')

const fetchPayments = async (page = 1) => {
  loading.value = true
  try {
    const res = await adminApi.getPayments({ page, ...filters.value })
    payments.value = res.data.data || []
    summary.value = res.data.summary || { pending_count: 0, completed_total: 0 }
    meta.value = res.data.meta || { current_page: 1, last_page: 1, total: 0 }
  } finally {
    loading.value = false
  }
}

const debouncedLoad = () => {
  clearTimeout(timer)
  timer = setTimeout(() => fetchPayments(1), 350)
}

const openAction = (payment, type) => {
  actionModal.value = { open: true, type, payment, note: '', saving: false, error: '' }
}

const submitAction = async () => {
  if (actionModal.value.type === 'reject' && actionModal.value.note.trim().length < 2) {
    actionModal.value.error = 'Vui lòng nhập lý do từ chối.'
    return
  }
  actionModal.value.saving = true
  actionModal.value.error = ''
  try {
    const id = actionModal.value.payment.id
    if (actionModal.value.type === 'approve') {
      await adminApi.approvePayment(id, { note: actionModal.value.note.trim() || null })
    } else {
      await adminApi.rejectPayment(id, { note: actionModal.value.note.trim() })
    }
    actionModal.value.open = false
    fetchPayments(meta.value.current_page)
  } catch (e) {
    actionModal.value.error = e.response?.data?.message || 'Thao tác thất bại'
  } finally {
    actionModal.value.saving = false
  }
}

onMounted(() => fetchPayments(1))
</script>
