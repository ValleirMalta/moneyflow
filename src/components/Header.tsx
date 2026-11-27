"use client";
import styles from "./Header.module.css";
import Image from "next/image";
interface HeaderProps {
    onToggleSidebar: () => void;
    open: boolean;  
}
import { usePathname } from "next/navigation";

export default function Header({
  onToggleSidebar,
  open,
}: HeaderProps) {
  const pathname = usePathname();
  console.log("pathname", pathname)
  return (
    <header className={styles.topbar}>

      <div>
        <button
          className={styles.hamburger}
          onClick={onToggleSidebar}
          aria-label="Menu"
        >
          {open ? (
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" width="20" height="20">
              <path d="M18 6L6 18M6 6l12 12"/>
            </svg>
          ) : (
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" width="20" height="20">
              <path d="M4 6h16M4 12h16M4 18h16"/>
            </svg>
          )}
        </button>
        <div className={styles.inforPage}>
          <p>Espaço pessoal</p>
          <h1>
            {pathname === "/dashboard" && "Visão Geral"}
            {pathname === "/accounts" && "Meses"}
            {pathname === "/categories" && "Categorias"}
            {pathname === "/recurring" && "Recorrências"}
            {pathname === "/settings" && "Configurações"}
          </h1>
        </div>
      </div>

      <button className={styles.userButton}>
        <div className={styles.userInitials}>VM</div>
        Valleir Malta
      </button>
    </header>
  );
}