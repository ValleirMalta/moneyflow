"use client";
import { createClient } from "@/lib/supabase/client";
import { useRouter } from "next/navigation";
import { useState, useEffect } from "react";
import styles from "./dashboard.module.css";

export default function Dashboard() {
  const router = useRouter();
  const [loading, setLoading] = useState(false);
  // const [profiles, setProfiles] = useState<any[]>([]);
  // const [error, setError] = useState<any>(null);
  // const [fetching, setFetching] = useState(true);

  const supabase = createClient();



  async function handleLogout() {
    setLoading(true);
    await supabase.auth.signOut();
    router.push("/login");
    router.refresh();
  }

  return (
    <main className={styles.dashboard}>
      <button 
        onClick={handleLogout} 
        disabled={loading}
        style={{
          display: "flex",
          alignItems: "center",
          gap: "8px",
          background: "transparent",
          border: "none",
          cursor: "pointer",
          color: "inherit"
        }}
      >
        {loading ? "A sair..." : "Terminar sessão"}
      </button>

    

      <header className={styles.title}>
        <h1>Dashboard</h1>
      </header>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>

      <div className={styles.currentMonth}>
        <h2 className={styles.titleCurrentMonth}>Mês Atual</h2>
        <p className={styles.Month}>Abril 2025</p>
        <ul>
          <li>
            <span>Renda</span>
            <p>R$ 5.800</p>
          </li>
          <li>
            <span>Dívidas</span>
            <p>R$ 3.340</p>
          </li>
          <li>
            <span>Saldo</span>
            <p>R$ 6.700</p>
          </li>
          <li>
            <span>Progresso</span>
            <p>44% Pago</p>
          </li>
        </ul>
      </div>
      <div>
        <h2>Histórico de meses</h2>
      </div>
    </main>
  );
}