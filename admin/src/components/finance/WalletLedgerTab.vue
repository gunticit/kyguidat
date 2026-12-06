<template>
  <div>
    <!-- Summary -->
    <div class="grid grid-cols-1 md:grid-cols-4 gap-4 mb-5">
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-green-500">
        <p class="text-xs text-gray-500">Tổng tiền nạp vào ví</p>
        <p class="text-xl font-bold text-green-600">{{ formatCurrency(summary.total_deposits) }}</p>
      </div>
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-indigo-500">
        <p class="text-xs text-gray-500">Admin cộng thủ công</p>
        <p class="text-xl font-bold text-indigo-600">{{ formatCurrency(summary.total_admin_topups) }}</p>
      </div>
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-blue-500">
        <p class="text-xs text-gray-500">Tổng chi mua gói</p>
        <p class="text-xl font-bold text-blue-600">{{ formatCurrency(summary.total_purchases) }}</p>
      </div>
      <div class="bg-white rounded-lg shadow-sm p-4 border-l-4 border-amber-500">
        <p class="text-xs text-gray-500">Tổng hoàn tiền hủy gói</p>
        <p class="text-xl font-bold text-amber-600">{{ formatCurrency(summary.total_refunds) }}</p>
      </div>
    </div>

    <!-- Filters -->
    <div class="bg-white rounded-lg shadow-sm p-4 mb-5 flex flex-wrap gap-3">
      <input v-model="filters.search" @input="debouncedLoad" type="text"
             placeholder="Tìm mô tả, ghi chú, tên, email, SĐT khách hàng..."
             class="flex-1 min-w-[220px] px-3 py-2 border rounded-lg text-sm" />
      <select v-model="filters.type" @change="fetchLedger(1)" class="px-3 py-2 border rounded-lg text-sm">
        <option value="">Tất cả loại GD</option>
        <option value="deposit">Nạp tiền</option>
        <option value="admin_topup">Admin cộng tay</option>
        <option value="purchase">Mua gói đăng bài</option>
        <option value="refund">Hoàn tiền hủy gói</option>
      </select>
    </div>

    <!-- Table -->
    <div class="bg-white rounded-lg shadow-sm overflow-x-auto">
      <table class="w-full text-sm">
        <thead class="bg-gray-50 text-left text-xs text-gray-500 uppercase">
          <tr>
            <th class="px-4 py-3">ID</th>
            <th class="px-4 py-3">Khách hàng</th>
            <th class="px-4 py-3">Loại</th>
            <th class="px-4 py-3">Biến động</th>
            <th class="px-4 py-3">Số dư trước → sau</th>
            <th class="px-4 py-3">Diễn giải & Ghi chú</th>
            <th class="px-4 py-3">Admin thực hiện</th>
            <th class="px-4 py-3">Thời gian</th>
          </tr>
        </thead>
        <tbody class="divide-y">
          <tr v-if="loading"><td colspan="8" class="px-4 py-8 text-center text-gray-400">Đang tải...</td></tr>
          <tr v-else-if="rows.length === 0"><td colspan="8" class="px-4 py-8 text-center text-gray-400">Chưa có lịch sử giao dịch ví</td></tr>
          <tr v-else v-for="tx in rows" :key="tx.id" class="hover:bg-gray-50">
            <td class="px-4 py-3 text-xs text-gray-500">#{{ tx.id }}</td>
            <td class="px-4 py-3">
              <div class="font-medium text-gray-900">{{ tx.wallet?.user?.name || 'N/A' }}</div>
              <div class="text-xs text-gray-500">{{ tx.wallet?.user?.phone || tx.wallet?.user?.email }}</div>
            </td>
            <td class="px-4 py-3">
              <span :class="typeClass(tx.type)" class="px-2 py-1 rounded-full text-xs font-medium">{{ typeLabel(tx.type) }}</span>
            </td>
            <td class="px-4 py-3 font-bold" :class="Number(tx.amount) >= 0 ? 'text-green-600' : 'text-red-600'">
              {{ Number(tx.amount) >= 0 ? '+' : '' }}{{ formatCurrency(tx.amount) }}
            </td>
            <td class="px-4 py-3 text-xs text-gray-600 whitespace-nowrap">
              {{ formatCurrency(tx.balance_before) }} → <strong>{{ formatCurrency(tx.balance_after) }}</strong>
            </td>
            <td class="px-4 py-3 text-xs max-w-[260px]">
              <div class="text-gray-800">{{ tx.description }}</div>
              <div v-if="tx.note" class="text-gray-500 mt-0.5">Ghi chú: {{ tx.note }}</div>
            </td>
            <td class="px-4 py-3 text-xs text-gray-600">{{ tx.admin?.name || 'Hệ thống' }}</td>
            <td class="px-4 py-3 text-xs text-gray-500 whitespace-nowrap">{{ formatDateTime(tx.created_at) }}</td>
          </tr>
        </tbody>
      </table>
    </div>

    <div v-if="meta.last_page > 1" class="flex justify-center gap-2 mt-4">
      <button @click="fetchLedger(meta.current_page - 1)" :disabled="meta.current_page <= 1" class="px-3 py-1 border rounded disabled:opacity-50 text-sm">← Trước</button>
      <span class="px-3 py-1 text-sm text-gray-600">{{ meta.current_page }} / {{ meta.last_page }}</span>
      <button @click="fetchLedger(meta.current_page + 1)" :disabled="meta.current_page >= meta.last_page" class="px-3 py-1 border rounded disabled:opacity-50 text-sm">Sau →</button>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { adminApi } from '@/services/api'

const rows = ref([])
const summary = ref({})
const meta = ref({ current_page: 1, last_page: 1, total: 0 })
const loading = ref(false)
const filters = ref({ search: '', type: '' })
let timer = null

const formatCurrency = (v) => new Intl.NumberFormat('vi-VN').format(Number(v || 0)) + ' đ'
const formatDateTime = (d) => d ? new Date(d).toLocaleString('vi-VN') : ''
const typeLabel = (t) => ({
  deposit: 'Nạp tiền',
  admin_topup: 'Admin cộng tay',
  purchase: 'Mua gói',
  refund: 'Hoàn tiền',
  withdraw: 'Rút tiền',
}[t] || t)
const typeClass = (t) => ({
  deposit: 'bg-green-100 text-green-800',
  admin_topup: 'bg-indigo-100 text-indigo-800',
  purchase: 'bg-blue-100 text-blue-800',
  refund: 'bg-amber-100 text-amber-800',
}[t] || 'bg-gray-100 text-gray-700')

const fetchLedger = async (page = 1) => {
  loading.value = true
  try {
    const res = await adminApi.getTransactions({ page, ...filters.value })
    rows.value = res.data.data || []
    summary.value = res.data.summary || {}
    meta.value = res.data.meta || { current_page: 1, last_page: 1, total: 0 }
  } finally {
    loading.value = false
  }
}

const debouncedLoad = () => {
  clearTimeout(timer)
  timer = setTimeout(() => fetchLedger(1), 350)
}

onMounted(() => fetchLedger(1))
</script>
