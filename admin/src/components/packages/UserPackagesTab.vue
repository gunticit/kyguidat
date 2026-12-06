<template>
  <div>
    <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-5">
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-green-500">
        <p class="text-xs text-gray-500">Gói đang hoạt động</p>
        <p class="text-2xl font-bold text-green-600">{{ summary.active_count || 0 }}</p>
      </div>
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-red-500">
        <p class="text-xs text-gray-500">Gói đã hủy</p>
        <p class="text-2xl font-bold text-red-600">{{ summary.cancelled_count || 0 }}</p>
      </div>
    </div>

    <div class="bg-white rounded-lg shadow-sm p-4 mb-5 flex flex-wrap gap-3">
      <input v-model="filters.search" @input="debouncedLoad" type="text"
             placeholder="Tìm tên, email, SĐT khách hàng, tên gói, mã GD..."
             class="flex-1 min-w-[220px] px-3 py-2 border rounded-lg text-sm" />
      <select v-model="filters.status" @change="fetchList(1)" class="px-3 py-2 border rounded-lg text-sm">
        <option value="">Tất cả trạng thái</option>
        <option value="active">Đang hoạt động</option>
        <option value="expired">Hết hạn</option>
        <option value="cancelled">Đã hủy</option>
      </select>
    </div>

    <div class="bg-white rounded-lg shadow-sm overflow-x-auto">
      <table class="w-full text-sm">
        <thead class="bg-gray-50 text-left text-xs text-gray-500 uppercase">
          <tr>
            <th class="px-4 py-3">Khách hàng</th>
            <th class="px-4 py-3">Gói đăng bài</th>
            <th class="px-4 py-3">Đã trả</th>
            <th class="px-4 py-3">Thời hạn</th>
            <th class="px-4 py-3">Lượt đăng</th>
            <th class="px-4 py-3">Trạng thái</th>
            <th class="px-4 py-3">Thông tin hủy / hoàn</th>
            <th class="px-4 py-3 text-right">Thao tác</th>
          </tr>
        </thead>
        <tbody class="divide-y">
          <tr v-if="loading"><td colspan="8" class="px-4 py-8 text-center text-gray-400">Đang tải...</td></tr>
          <tr v-else-if="items.length === 0"><td colspan="8" class="px-4 py-8 text-center text-gray-400">Chưa có khách đăng ký gói nào</td></tr>
          <tr v-else v-for="up in items" :key="up.id" class="hover:bg-gray-50">
            <td class="px-4 py-3">
              <div class="font-medium text-gray-900">{{ up.user?.name || 'N/A' }}</div>
              <div class="text-xs text-gray-500">{{ up.user?.phone || up.user?.email }}</div>
            </td>
            <td class="px-4 py-3">
              <div class="font-medium">{{ up.posting_package?.name || 'N/A' }}</div>
              <div class="text-xs text-gray-400 font-mono">{{ up.transaction_id }}</div>
            </td>
            <td class="px-4 py-3 font-semibold">{{ formatCurrency(up.amount_paid) }}</td>
            <td class="px-4 py-3 text-xs text-gray-600">
              <div>{{ formatDate(up.started_at) }} → {{ formatDate(up.expires_at) }}</div>
              <div class="text-indigo-600 font-medium">Còn {{ up.remaining_days }}/{{ up.total_days }} ngày</div>
            </td>
            <td class="px-4 py-3 text-xs">
              Đã dùng: <strong>{{ up.posts_used }}</strong><br />
              Còn lại: <strong>{{ up.remaining_posts }}</strong>
            </td>
            <td class="px-4 py-3">
              <span :class="statusClass(up.status)" class="px-2 py-1 rounded-full text-xs font-medium">{{ statusLabel(up.status) }}</span>
            </td>
            <td class="px-4 py-3 text-xs text-gray-600 max-w-[210px]">
              <template v-if="up.status === 'cancelled'">
                <div>Hoàn: <strong>{{ formatCurrency(up.refund_amount || 0) }}</strong> ({{ refundLabel(up.refund_mode) }})</div>
                <div v-if="up.cancelled_by?.name">Bởi: {{ up.cancelled_by.name }}</div>
                <div v-if="up.cancel_reason" class="truncate" :title="up.cancel_reason">{{ up.cancel_reason }}</div>
              </template>
              <span v-else class="text-gray-400">—</span>
            </td>
            <td class="px-4 py-3 text-right">
              <button v-if="up.status === 'active'" @click="openCancel(up)"
                      class="px-3 py-1 bg-red-600 text-white rounded text-xs hover:bg-red-700">
                Hủy gói
              </button>
              <span v-else class="text-xs text-gray-400">—</span>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <div v-if="meta.last_page > 1" class="flex justify-center gap-2 mt-4">
      <button @click="fetchList(meta.current_page - 1)" :disabled="meta.current_page <= 1" class="px-3 py-1 border rounded disabled:opacity-50 text-sm">← Trước</button>
      <span class="px-3 py-1 text-sm text-gray-600">{{ meta.current_page }} / {{ meta.last_page }}</span>
      <button @click="fetchList(meta.current_page + 1)" :disabled="meta.current_page >= meta.last_page" class="px-3 py-1 border rounded disabled:opacity-50 text-sm">Sau →</button>
    </div>

    <CancelUserPackageModal :open="cancelModal.open" :user-package="cancelModal.target"
                            @close="cancelModal.open = false" @cancelled="fetchList(meta.current_page)" />
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { adminApi } from '@/services/api'
import CancelUserPackageModal from './CancelUserPackageModal.vue'

const items = ref([])
const summary = ref({})
const meta = ref({ current_page: 1, last_page: 1, total: 0 })
const loading = ref(false)
const filters = ref({ search: '', status: '' })
const cancelModal = ref({ open: false, target: null })
let timer = null

const formatCurrency = (v) => new Intl.NumberFormat('vi-VN').format(Number(v || 0)) + ' đ'
const formatDate = (d) => d ? new Date(d).toLocaleDateString('vi-VN') : ''
const statusLabel = (s) => ({ active: 'Hoạt động', expired: 'Hết hạn', cancelled: 'Đã hủy' }[s] || s)
const statusClass = (s) => ({
  active: 'bg-green-100 text-green-800',
  expired: 'bg-gray-100 text-gray-600',
  cancelled: 'bg-red-100 text-red-800',
}[s] || 'bg-gray-100 text-gray-600')
const refundLabel = (m) => ({ full: 'Toàn phần', prorated: 'Theo ngày', none: 'Không hoàn' }[m] || m)

const fetchList = async (page = 1) => {
  loading.value = true
  try {
    const res = await adminApi.getUserPackages({ page, ...filters.value })
    items.value = res.data.data || []
    summary.value = res.data.summary || {}
    meta.value = res.data.meta || { current_page: 1, last_page: 1, total: 0 }
  } finally {
    loading.value = false
  }
}

const debouncedLoad = () => {
  clearTimeout(timer)
  timer = setTimeout(() => fetchList(1), 350)
}

const openCancel = (up) => {
  cancelModal.value = { open: true, target: up }
}

onMounted(() => fetchList(1))
</script>
