import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "PropFlow | Real Estate Automation", description: "Real estate CRM and business automation by Brandwave Ad World." };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="en"><body>{children}</body></html>; }
