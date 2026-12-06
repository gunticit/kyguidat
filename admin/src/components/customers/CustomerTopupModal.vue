<template>
  <div v-if="open && customer" class="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
    <div class="bg-white rounded-xl shadow-xl w-full max-w-md p-6">
      <div class="flex justify-between items-center mb-3">
        <h3 class="text-lg font-bold text-gray-900">Cộng tiền thủ công vào ví</h3>
        <button @click="$emit('close')" class="text-gray-400 hover:text-gray-600 text-xl leading-none">×</button>
      </div>

      <div class="bg-gray-50 rounded-lg p-3 text-sm mb-4">
        <div class="font-medium text-gray-900">{{ customer.name }}</div>
        <div class="text-xs text-gray-500">{{ customer.phone || customer.email }}</div>
        <div class="mt-1 text-xs">
          Số dư hiện tại: <strong class="text-green-700">{{ formatCurrency(customer.wallet?.balance || 0) }}</strong>
        </div>
      </div>

      <div class="mb-3">
        <label class="block text-sm font-medium text-gray-700 mb-1">Số tiền cộng (VNĐ) *</label>
        <div class="flex flex-wrap gap-1.5 mb-2">
          <button v-for="q in [50000, 100000, 200000, 500000, 1000000]" :key="q" type="button"
                  @click="amount = q"
                  class="px-2.5 py-1 border rounded text-xs hover:bg-indigo-50"
                  :class="Number(amount) === q ? 'border-indigo-600 bg-indigo-50 text-indigo-700 font-semibold' : 'border-gray-200'">
            {{ formatCurrency(q) }}
          </button>
        </div>
        <input v-model.number="amount" type="number" min="1000" step="1000"
               class="w-full px-3 py-2 border rounded-lg text-sm" placeholder="Nhập số tiền..." />
      </div>

      <div class="mb-4">
        <label class="block text-sm font-medium text-gray-700 mb-1">Lý do / Ghi chú đối soát *</label>
        <textarea v-model="note" rows="3" class="w-full px-3 py-2 border rounded-lg text-sm"
                  placeholder="VD: Khách chuyển khoản trực tiếp vào BIDV, SĐT 090..."></textarea>
      </div>

      <p v-if="error" class="text-red-600 text-xs mb-3">{{ error }}</p>

      <div class="flex justify-end gap-2 pt-2 border-t">
        <button @click="$emit('close')" class="px-4 py-2 border rounded-lg text-sm">Hủy</button>
        <button @click="submit" :disabled="saving" class="px-4 py-2 bg-green-600 text-white rounded-lg text-sm hover:bg-green-700 disabled:opacity-50">
          {{ saving ? 'Đang xử lý...' : 'Xác nhận cộng tiền' }}
        </button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, watch } from 'vue'
import { adminApi } from '@/services/api'

const props = defineProps({ open: Boolean, customer: Object })
const emit = defineEmits(['close', 'success'])

const amount = ref(100000)
const note = ref('')
const saving = ref(false)
const error = ref('')

watch(() => props.open, (val) => {
  if (val) {
    amount.value = 100000
    note.value = ''
    error.value = ''
  }
})

const formatCurrency = (v) => new Intl.NumberFormat('vi-VN').format(Number(v || 0)) + ' đ'

const submit = async () => {
  if (!amount.value || Number(amount.value) < 1000) {
    error.value = 'Số tiền tối thiểu là 1.000 đ.'
    return
  }
  if (note.value.trim().length < 2) {
    error.value = 'Vui lòng nhập ghi chú đối soát.'
    return
  }
  saving.value = true
  error.value = ''
  try {
    await adminApi.topupCustomer(props.customer.id, {
      amount: Number(amount.value),
      note: note.value.trim(),
    })
    emit('success')
    emit('close')
  } catch (e) {
    error.value = e.response?.data?.message || 'Cộng tiền thất bại'
  } finally {
    saving.value = false
  }
}
</script>
