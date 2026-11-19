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


      <div>
        <p className={styles.name}>Moneyflow</p>
        <h1>
          {pathname === "/dashboard" && "Visão Geral"}
          {pathname === "/transactions" && "Movimentos"}
          {pathname === "/accounts" && "Contas"}
          {pathname === "/categories" && "Categorias"}
          {pathname === "/recurring" && "Recorrências"}
          {pathname === "/settings" && "Definições"}
        </h1>
      </div>
      <div>
        <button>
          <Image
            src="/icon/icon-user.svg"
            width={40}
            height={40}
            alt="Profile"
            unoptimized
          />
        </button>
      </div>
    </header>
  );
}