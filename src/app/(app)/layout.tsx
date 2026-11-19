"use client";
import { useState } from "react";
import Header from "@/components/Header";
import Sidebar from "@/components/Sidebar";
import styles from "./app.module.css";
 
export default function AppLayout({ children }: { children: React.ReactNode }) {

  const [open, setOpen] = useState(false);
 
  return (
    <div className={styles.appLayout}>
      <Header 
        open={open}  
        onToggleSidebar={() => setOpen(!open)} 
      />
      <Sidebar 
        open={open} 
        onClose={() => setOpen(false)}
      />
      <main className={styles.main}>
        {children}
      </main>
    </div>
  );
}
 