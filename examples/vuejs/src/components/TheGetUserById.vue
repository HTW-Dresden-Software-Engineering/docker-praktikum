<script setup lang="ts">
import { ref } from 'vue'
import {
  Card,
  CardHeader,
  CardTitle,
  CardFooter,
  CardDescription,
  CardContent,
} from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import type { User } from '@/types/models'
import { Input } from '@/components/ui/input'
import { apiFetch, errorText } from '@/lib/api'

const userId = ref<number | undefined>()
const foundUser = ref<User | null>(null)
const errorMessage = ref<string | null>(null)

const getUserById = async () => {
  if (!userId.value) return

  errorMessage.value = null
  foundUser.value = null
  try {
    foundUser.value = await apiFetch<User>(`/users/${userId.value}`)
  } catch (error) {
    errorMessage.value = errorText(error)
  }
}
</script>
<template>
  <Card>
    <CardHeader>
      <CardTitle>Get User by ID</CardTitle>
      <CardDescription>Fetch a user by their ID from the Backend API</CardDescription>
    </CardHeader>
    <CardContent>
      <div class="grid grid-cols-2 gap-4">
        <Input v-model="userId" type="number" placeholder="Enter User ID" class="h-fit" />
        <div v-if="foundUser" class="p-4 bg-gray-100 rounded-md">
          <h3 class="text-lg font-semibold">User Details:</h3>
          <p><strong>ID:</strong> {{ foundUser.id }}</p>
          <p><strong>Name:</strong> {{ foundUser.name }}</p>
          <p><strong>Email:</strong> {{ foundUser.email }}</p>
        </div>
        <p v-if="errorMessage" class="text-red-600">Error: {{ errorMessage }}</p>
      </div>
    </CardContent>
    <CardFooter>
      <Button @click="getUserById" class="btn btn-primary" :disabled="!userId">Get User</Button>
    </CardFooter>
  </Card>
</template>
