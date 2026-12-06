<template>
  <div v-if="popupState.open" @click="closePopup(false)"
       class="fixed inset-0 z-[9999] bg-black/55 backdrop-blur-xs flex items-center justify-center p-4">
    <div @click.stop class="bg-white rounded-2xl shadow-2xl w-full max-w-md p-6 relative animate-fadeIn">
      <button @click="closePopup(false)" class="absolute top-3.5 right-3.5 text-gray-400 hover:text-gray-600 p-1 rounded-lg">
        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"/>
        </svg>
      </button>

      <div class="text-center">
        <div :class="iconWrapClass" class="w-14 h-14 rounded-full mx-auto mb-4 flex items-center justify-center">
          <svg v-if="popupState.type === 'success'" class="w-7 h-7 text-green-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7"/>
          </svg>
          <svg v-else-if="popupState.type === 'error'" class="w-7 h-7 text-red-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4m0 4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
          </svg>
          <svg v-else-if="popupState.type === 'warning'" class="w-7 h-7 text-amber-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z"/>
          </svg>
          <svg v-else class="w-7 h-7 text-indigo-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"/>
          </svg>
        </div>

        <h3 class="text-lg font-bold text-gray-900 mb-2">{{ popupState.title }}</h3>
        <p class="text-sm text-gray-600 whitespace-pre-line mb-6">{{ popupState.message }}</p>
      </div>

      <div class="flex gap-3">
        <button v-if="popupState.mode === 'confirm'" @click="closePopup(false)"
                class="flex-1 px-4 py-2.5 border border-gray-300 rounded-xl text-sm font-medium text-gray-700 hover:bg-gray-50">
          {{ popupState.cancelText }}
        </button>
        <button @click="closePopup(true)" :class="confirmBtnClass"
                class="flex-1 px-4 py-2.5 rounded-xl text-sm font-semibold text-white transition">
          {{ popupState.confirmText }}
        </button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed } from 'vue'
import { popupState, closePopup } from '@/utils/popup'

const iconWrapClass = computed(() => ({
  success: 'bg-green-100',
  error: 'bg-red-100',
  warning: 'bg-amber-100',
  info: 'bg-indigo-100',
}[popupState.type] || 'bg-indigo-100'))

const confirmBtnClass = computed(() => {
  if (popupState.type === 'error') return 'bg-red-600 hover:bg-red-700'
  if (popupState.type === 'success') return 'bg-green-600 hover:bg-green-700'
  return 'bg-indigo-600 hover:bg-indigo-700'
})
</script>
