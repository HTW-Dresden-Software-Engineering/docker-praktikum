<script setup lang="ts">
import { ref } from 'vue'
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
  CardFooter,
} from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import type { User } from '@/types/models'
import { apiFetch, errorText } from '@/lib/api'

const users = ref<User[]>([])
const loaded = ref(false)
const errorMessage = ref<string | null>(null)

const getUsers = async () => {
  errorMessage.value = null
  try {
    users.value = await apiFetch<User[]>('/users')
    loaded.value = true
  } catch (error) {
    users.value = []
    loaded.value = false
    errorMessage.value = errorText(error)
  }
}
</script>
<template>
  <Card>
    <CardHeader>
      <CardTitle>List Users</CardTitle>
      <CardDescription> List all Users from the Backend API </CardDescription>
    </CardHeader>
    <CardContent>
      <ul class="list-disc pl-5">
        <li v-for="user in users" :key="user.id">
          {{ user.id }} {{ user.name }} ({{ user.email }})
        </li>
      </ul>
      <p v-if="errorMessage" class="text-red-600">Error: {{ errorMessage }}</p>
      <p v-else-if="!loaded" class="text-gray-500">Click "Get Users" to load the users.</p>
      <p v-else-if="users.length === 0">No users found.</p>
    </CardContent>
    <CardFooter>
      <Button @click="getUsers" class="btn btn-primary">Get Users</Button>
    </CardFooter>
  </Card>
</template>
