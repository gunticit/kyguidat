<template>
  <div class="min-h-screen bg-gray-100">
    <router-view />
    <PopupHost />
  </div>
</template>

<script setup>
import PopupHost from '@/components/ui/PopupHost.vue'
</script>
