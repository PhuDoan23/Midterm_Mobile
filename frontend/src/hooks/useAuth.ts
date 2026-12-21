import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query"
import { useNavigate } from "@tanstack/react-router"

import {
  type Body_login_login_access_token as AccessToken,
  LoginService,
  type UserPublic,
  type UserRegister,
  UsersService,
} from "@/client"
import {
  clearDemoUser,
  DEMO_LECTURER,
  DEMO_STUDENT,
  getDemoUser,
  IS_DEMO_MODE,
  setDemoUser,
} from "@/lib/demoStore"
import { handleError } from "@/utils"
import useCustomToast from "./useCustomToast"

const isLoggedIn = () => {
  return localStorage.getItem("access_token") !== null
}

const useAuth = () => {
  const navigate = useNavigate()
  const queryClient = useQueryClient()
  const { showErrorToast } = useCustomToast()

  const { data: user } = useQuery<UserPublic | null, Error>({
    queryKey: ["currentUser"],
    queryFn: async () => {
      if (IS_DEMO_MODE) {
        return getDemoUser() ?? DEMO_STUDENT
      }
      return (await UsersService.readUserMe()).data
    },
    enabled: isLoggedIn(),
  })

  const signUpMutation = useMutation({
    mutationFn: async (data: UserRegister) => {
      if (IS_DEMO_MODE) {
        setDemoUser({
          id: `demo-${Date.now()}`,
          email: data.email,
          full_name: data.full_name ?? "Sinh viên Demo",
          is_active: true,
          is_superuser: false,
          created_at: new Date().toISOString(),
        })
        return
      }
      return UsersService.registerUser({ body: data })
    },
    onSuccess: () => {
      navigate({ to: IS_DEMO_MODE ? "/" : "/login" })
    },
    onError: handleError.bind(showErrorToast),
    onSettled: () => {
      queryClient.invalidateQueries({ queryKey: ["users"] })
    },
  })

  const login = async (data: AccessToken) => {
    if (IS_DEMO_MODE) {
      const isAdmin =
        data.username.toLowerCase().includes("admin") ||
        data.username.toLowerCase().includes("lecturer")
      setDemoUser(
        isAdmin
          ? { ...DEMO_LECTURER, email: data.username }
          : { ...DEMO_STUDENT, email: data.username },
      )
      return
    }
    const response = await LoginService.loginAccessToken({
      body: data,
    })
    localStorage.setItem("access_token", response.data.access_token)
  }

  const loginMutation = useMutation({
    mutationFn: login,
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ["currentUser"] })
      navigate({ to: "/" })
    },
    onError: handleError.bind(showErrorToast),
  })

  const loginAsDemoRole = (role: "lecturer" | "student") => {
    setDemoUser(role === "lecturer" ? DEMO_LECTURER : DEMO_STUDENT)
    queryClient.invalidateQueries({ queryKey: ["currentUser"] })
    navigate({ to: "/" })
  }

  const logout = () => {
    if (IS_DEMO_MODE) {
      clearDemoUser()
    } else {
      localStorage.removeItem("access_token")
    }
    queryClient.clear()
    navigate({ to: "/login" })
  }

  return {
    signUpMutation,
    loginMutation,
    loginAsDemoRole,
    logout,
    user,
  }
}

export { isLoggedIn }
export default useAuth
