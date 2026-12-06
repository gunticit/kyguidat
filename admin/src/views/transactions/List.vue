<template>
  <div class="flex h-screen">
    <Sidebar ref="sidebar" />
    <div class="flex-1 overflow-auto bg-gray-100">
      <Header @toggle-sidebar="$refs.sidebar?.open()" />
      <main class="p-3 sm:p-6">
        <div class="flex justify-between items-center mb-5">
          <h1 class="text-2xl font-bold text-gray-800">Quản lý Giao dịch & Tài chính</h1>
        </div>

        <div class="border-b border-gray-200 mb-6 flex gap-6">
          <button @click="activeTab = 'payments'"
                  :class="['pb-3 text-sm font-medium border-b-2 transition',
                    activeTab === 'payments' ? 'border-indigo-600 text-indigo-600' : 'border-transparent text-gray-500 hover:text-gray-700']">
            Yêu cầu nạp tiền (Duyệt thủ công)
          </button>
          <button @click="activeTab = 'ledger'"
                  :class="['pb-3 text-sm font-medium border-b-2 transition',
                    activeTab === 'ledger' ? 'border-indigo-600 text-indigo-600' : 'border-transparent text-gray-500 hover:text-gray-700']">
            Lịch sử biến động ví
          </button>
        </div>

        <DepositRequestsTab v-if="activeTab === 'payments'" />
        <WalletLedgerTab v-else />
      </main>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import Sidebar from '@/components/layout/Sidebar.vue'
import Header from '@/components/layout/Header.vue'
import DepositRequestsTab from '@/components/finance/DepositRequestsTab.vue'
import WalletLedgerTab from '@/components/finance/WalletLedgerTab.vue'

const activeTab = ref('payments')
</script>
