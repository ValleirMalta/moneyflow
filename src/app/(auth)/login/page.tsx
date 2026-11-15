"use client";
import { createClient } from "@/lib/supabase/client";
import { useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import Input from "@/components/Input";
import styles from "../auth.module.css";
 
type Fields = "email" | "password";
type Errors = Partial<Record<Fields, string>>;

export default function LoginPage() {
  const router = useRouter();
 
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [errors, setErrors] = useState<Errors>({});
  const [loading, setLoading] = useState(false);

  function clearError(field: Fields) {
    setErrors(prev => {
      if (!prev[field]) return prev;
      const next = { ...prev };
      delete next[field];
      return next;
    });
  }
 
  function validate(): boolean {
    const next: Errors = {};
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
 
    if (!email) next.email = "Informe seu e-mail.";
    else if (!emailRegex.test(email)) next.email = "Informe um e-mail válido.";
 
    if (!password) next.password = "Informe sua senha.";
 
    setErrors(next);
    return Object.keys(next).length === 0;
  }
 
async function handleLogin() {
    if (!validate()) return;
    setLoading(true);
    
    const supabase = createClient();
    const { error } = await supabase.auth.signInWithPassword({
      email,
      password,
    });
    
    console.log(error);

    if (error) {
      let fieldToError: Fields = "email";
      let errorMessage = "Ocorreu um erro ao fazer login.";

      // Mapeia os erros comuns do Supabase para mensagens amigáveis em português
      if (error.message.includes("Invalid login credentials")) {
        errorMessage = "E-mail ou palavra-passe incorretos.";
      } else if (error.message.includes("Email not confirmed")) {
        errorMessage = "Por favor, confirme o seu e-mail antes de entrar.";
      } else if (error.message.includes("Too many requests")) {
        errorMessage = "Muitas tentativas falhadas. Tente novamente mais tarde.";
        fieldToError = "password";
      }

      setErrors({ [fieldToError]: errorMessage });
      setLoading(false);
      return;
    }

    router.push("/dashboard");
    router.refresh();
  }

  return (
    <div className={styles["form-box"]}>
      <div className={styles["form-header"]}>
        <h2 className={styles["form-title"]}>Welcome back</h2>
        <p className={styles["form-subtitle"]}>Log in with your account to continue.</p>
      </div>

      <div className={styles["form-fields"]}>
        <Input
          label="E-mail"
          type="email"
          placeholder="seu@email.com"
          leftIcon="email"
          value={email}
          onChange={e => { setEmail(e.target.value); clearError("email"); }}
          error={errors.email}
        />
        <Input
          label="Password"
          isPassword
          placeholder="••••••••"
          leftIcon="password"
          value={password}
          onChange={e => { setPassword(e.target.value); clearError("password"); }}
          error={errors.password}
        />

        <button
          className={styles["form-btn"]}
          onClick={handleLogin}
          disabled={loading}
        >
          {loading ? "Entering..." : "Sign in"}
          {!loading && (
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" width="15" height="15">
              <path d="M5 12h14M12 5l7 7-7 7"/>
            </svg>
          )}
        </button>
      </div>

      <p className={styles["footer-link"]}>
        {/* You don't have an account?  */}
        <a href="/register">Create account</a>
      </p>
    </div>
  );
}