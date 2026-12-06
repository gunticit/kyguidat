<template>
  <div v-if="open" class="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
    <div class="bg-white rounded-xl shadow-2xl w-full max-w-4xl max-h-[90vh] flex flex-col">
      <div class="flex justify-between items-center px-6 py-4 border-b">
        <div>
          <h3 class="text-lg font-bold text-gray-900">Chi tiết tài chính khách hàng</h3>
          <p v-if="detail" class="text-xs text-gray-500">
            {{ detail.customer?.name }} • {{ detail.customer?.phone || detail.customer?.email }}
          </p>
        </div>
        <button @click="$emit('close')" class="text-gray-400 hover:text-gray-600 text-2xl leading-none">×</button>
      </div>

      <div class="p-6 overflow-y-auto flex-1 space-y-6">
        <div v-if="loading" class="py-12 text-center text-gray-400">Đang tải dữ liệu...</div>
        <template v-else-if="detail">
          <div class="flex flex-wrap items-center justify-between gap-4 bg-indigo-50 rounded-xl p-4">
            <div>
              <p class="text-xs text-indigo-700">Số dư ví hiện tại</p>
              <p class="text-2xl font-bold text-indigo-900">{{ formatCurrency(detail.wallet?.balance || 0) }}</p>
            </div>
            <button @click="$emit('open-topup', detail.customer)"
                    class="px-4 py-2 bg-green-600 text-white rounded-lg text-sm font-medium hover:bg-green-700">
              + Cộng tiền thủ công
            </button>
          </div>

          <!-- Packages -->
          <div>
            <h4 class="text-sm font-bold text-gray-800 mb-2">Gói đã đăng ký ({{ detail.user_packages?.length || 0 }})</h4>
            <div class="border rounded-lg overflow-x-auto">
              <table class="w-full text-xs">
                <thead class="bg-gray-50 text-left text-gray-500">
                  <tr>
                    <th class="px-3 py-2">Gói</th>
                    <th class="px-3 py-2">Đã trả</th>
                    <th class="px-3 py-2">Thời hạn</th>
                    <th class="px-3 py-2">Trạng thái</th>
                    <th class="px-3 py-2 text-right">Thao tác</th>
                  </tr>
                </thead>
                <tbody class="divide-y">
                  <tr v-if="!detail.user_packages?.length"><td colspan="5" class="px-3 py-4 text-center text-gray-400">Chưa đăng ký gói</td></tr>
                  <tr v-for="up in detail.user_packages" :key="up.id">
                    <td class="px-3 py-2 font-medium">{{ up.posting_package?.name }}</td>
                    <td class="px-3 py-2">{{ formatCurrency(up.amount_paid) }}</td>
                    <td class="px-3 py-2">{{ formatDate(up.started_at) }} → {{ formatDate(up.expires_at) }} ({{ up.remaining_days }} ngày)</td>
                    <td class="px-3 py-2">
                      <span class="px-2 py-0.5 rounded-full font-medium"
                            :class="up.status === 'active' ? 'bg-green-100 text-green-800' : up.status === 'cancelled' ? 'bg-red-100 text-red-800' : 'bg-gray-100 text-gray-600'">
                        {{ up.status }}
                      </span>
                      <span v-if="up.status === 'cancelled' && up.refund_amount > 0" class="ml-1 text-amber-700">
                        (Hoàn {{ formatCurrency(up.refund_amount) }})
                      </span>
                    </td>
                    <td class="px-3 py-2 text-right">
                      <button v-if="up.status === 'active'" @click="openCancel(up)"
                              class="px-2 py-1 bg-red-600 text-white rounded hover:bg-red-700">Hủy gói</button>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

          <!-- Wallet Transactions -->
          <div>
            <h4 class="text-sm font-bold text-gray-800 mb-2">Biến động ví gần đây ({{ detail.wallet_transactions?.length || 0 }})</h4>
            <div class="border rounded-lg overflow-x-auto">
              <table class="w-full text-xs">
                <thead class="bg-gray-50 text-left text-gray-500">
                  <tr>
                    <th class="px-3 py-2">Loại</th>
                    <th class="px-3 py-2">Số tiền</th>
                    <th class="px-3 py-2">Trước → Sau</th>
                    <th class="px-3 py-2">Diễn giải & Ghi chú</th>
                    <th class="px-3 py-2">Admin</th>
                    <th class="px-3 py-2">Ngày</th>
                  </tr>
                </thead>
                <tbody class="divide-y">
                  <tr v-if="!detail.wallet_transactions?.length"><td colspan="6" class="px-3 py-4 text-center text-gray-400">Chưa có biến động ví</td></tr>
                  <tr v-for="tx in detail.wallet_transactions" :key="tx.id">
                    <td class="px-3 py-2 font-medium">{{ tx.type }}</td>
                    <td class="px-3 py-2 font-bold" :class="Number(tx.amount) >= 0 ? 'text-green-600' : 'text-red-600'">
                      {{ Number(tx.amount) >= 0 ? '+' : '' }}{{ formatCurrency(tx.amount) }}
                    </td>
                    <td class="px-3 py-2 whitespace-nowrap">{{ formatCurrency(tx.balance_before) }} → {{ formatCurrency(tx.balance_after) }}</td>
                    <td class="px-3 py-2">{{ tx.description }} <span v-if="tx.note" class="text-gray-500">({{ tx.note }})</span></td>
                    <td class="px-3 py-2">{{ tx.admin?.name || 'Hệ thống' }}</td>
                    <td class="px-3 py-2 whitespace-nowrap">{{ formatDateTime(tx.created_at) }}</td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </template>
      </div>
    </div>

    <CancelUserPackageModal :open="cancelModal.open" :user-package="cancelModal.target"
                            :customer-name="detail?.customer?.name || ''"
                            @close="cancelModal.open = false" @cancelled="onUpdated" />
  </div>
</template>

<script setup>
import { ref, watch } from 'vue'
import { adminApi } from '@/services/api'
import CancelUserPackageModal from '@/components/packages/CancelUserPackageModal.vue'

const props = defineProps({ open: Boolean, customerId: Number })
const emit = defineEmits(['close', 'open-topup', 'updated'])

const loading = ref(false)
const detail = ref(null)
const cancelModal = ref({ open: false, target: null })

const formatCurrency = (v) => new Intl.NumberFormat('vi-VN').format(Number(v || 0)) + ' đ'
const formatDate = (d) => d ? new Date(d).toLocaleDateString('vi-VN') : ''
const formatDateTime = (d) => d ? new Date(d).toLocaleString('vi-VN') : ''

const load = async () => {
  if (!props.customerId) return
  loading.value = true
  try {
    const res = await adminApi.getCustomerDetail(props.customerId)
    detail.value = res.data.data
  } finally {
    loading.value = false
  }
}

const openCancel = (up) => {
  cancelModal.value = { open: true, target: up }
}

const onUpdated = () => {
  load()
  emit('updated')
}

watch(() => [props.open, props.customerId], ([open]) => {
  if (open) load()
})

defineExpose({ reload: load })
</script>
