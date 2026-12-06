<template>
  <div v-if="open && userPackage" class="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
    <div class="bg-white rounded-xl shadow-xl w-full max-w-lg p-6 max-h-[90vh] overflow-y-auto">
      <div class="flex justify-between items-center mb-3">
        <h3 class="text-lg font-bold text-gray-900">Hủy gói đăng bài của khách</h3>
        <button @click="$emit('close')" class="text-gray-400 hover:text-gray-600 text-xl leading-none">×</button>
      </div>

      <div class="bg-gray-50 rounded-lg p-3 text-sm mb-4 space-y-1">
        <div>Khách hàng: <strong>{{ userPackage.user?.name || customerName }}</strong></div>
        <div>Gói: <strong>{{ userPackage.posting_package?.name }}</strong></div>
        <div>Đã thanh toán: <strong>{{ formatCurrency(userPackage.amount_paid) }}</strong></div>
        <div>
          Thời gian còn lại:
          <strong>{{ userPackage.remaining_days }} / {{ userPackage.total_days }} ngày</strong>
          (hết hạn {{ formatDate(userPackage.expires_at) }})
        </div>
      </div>

      <div class="mb-4">
        <label class="block text-sm font-medium text-gray-700 mb-2">Phương án hoàn tiền về ví khách *</label>
        <div class="space-y-2">
          <label class="flex items-start gap-2.5 p-3 border rounded-lg cursor-pointer"
                 :class="refundMode === 'prorated' ? 'border-indigo-600 bg-indigo-50/40' : 'border-gray-200'">
            <input type="radio" v-model="refundMode" value="prorated" class="mt-1" />
            <div class="text-sm">
              <div class="font-medium text-gray-900">Hoàn theo số ngày còn lại (làm tròn 1.000đ)</div>
              <div class="text-xs text-indigo-700 font-semibold">
                Hoàn vào ví: {{ formatCurrency(userPackage.prorated_refund_preview) }}
              </div>
            </div>
          </label>

          <label class="flex items-start gap-2.5 p-3 border rounded-lg cursor-pointer"
                 :class="refundMode === 'full' ? 'border-indigo-600 bg-indigo-50/40' : 'border-gray-200'">
            <input type="radio" v-model="refundMode" value="full" class="mt-1" />
            <div class="text-sm">
              <div class="font-medium text-gray-900">Hoàn toàn phần</div>
              <div class="text-xs text-green-700 font-semibold">
                Hoàn vào ví: {{ formatCurrency(userPackage.amount_paid) }}
              </div>
            </div>
          </label>

          <label class="flex items-start gap-2.5 p-3 border rounded-lg cursor-pointer"
                 :class="refundMode === 'none' ? 'border-indigo-600 bg-indigo-50/40' : 'border-gray-200'">
            <input type="radio" v-model="refundMode" value="none" class="mt-1" />
            <div class="text-sm">
              <div class="font-medium text-gray-900">Không hoàn tiền</div>
              <div class="text-xs text-gray-500">Hoàn vào ví: 0 đ</div>
            </div>
          </label>
        </div>
      </div>

      <div class="mb-4">
        <label class="block text-sm font-medium text-gray-700 mb-1">Lý do hủy gói *</label>
        <textarea v-model="reason" rows="3" class="w-full px-3 py-2 border rounded-lg text-sm"
                  placeholder="VD: Khách yêu cầu hủy gói do ngừng kinh doanh..."></textarea>
      </div>

      <p v-if="error" class="text-red-600 text-xs mb-3">{{ error }}</p>

      <div class="flex justify-end gap-2 pt-2 border-t">
        <button @click="$emit('close')" class="px-4 py-2 border rounded-lg text-sm">Đóng</button>
        <button @click="submit" :disabled="saving" class="px-4 py-2 bg-red-600 text-white rounded-lg text-sm hover:bg-red-700 disabled:opacity-50">
          {{ saving ? 'Đang xử lý...' : 'Xác nhận hủy gói' }}
        </button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, watch } from 'vue'
import { adminApi } from '@/services/api'

const props = defineProps({
  open: Boolean,
  userPackage: Object,
  customerName: { type: String, default: '' },
})
const emit = defineEmits(['close', 'cancelled'])

const refundMode = ref('prorated')
const reason = ref('')
const saving = ref(false)
const error = ref('')

watch(() => props.open, (val) => {
  if (val) {
    refundMode.value = 'prorated'
    reason.value = ''
    error.value = ''
  }
})

const formatCurrency = (v) => new Intl.NumberFormat('vi-VN').format(Number(v || 0)) + ' đ'
const formatDate = (d) => d ? new Date(d).toLocaleDateString('vi-VN') : ''

const submit = async () => {
  if (reason.value.trim().length < 2) {
    error.value = 'Vui lòng nhập lý do hủy gói.'
    return
  }
  saving.value = true
  error.value = ''
  try {
    await adminApi.cancelUserPackage(props.userPackage.id, {
      refund_mode: refundMode.value,
      reason: reason.value.trim(),
    })
    emit('cancelled')
    emit('close')
  } catch (e) {
    error.value = e.response?.data?.message || 'Không thể hủy gói'
  } finally {
    saving.value = false
  }
}
</script>
