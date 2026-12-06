import type { Metadata } from 'next';
import { Toaster } from 'react-hot-toast';
import './globals.css';
import TelegramChat from '@/components/TelegramChat';
import PopupDialog from '@/components/ui/PopupDialog';

export const metadata: Metadata = {
    title: 'Khodat - Nền tảng Ký gửi',
    description: 'Nền tảng ký gửi uy tín, an toàn và nhanh chóng',
};

export default function RootLayout({
    children,
}: {
    children: React.ReactNode;
}) {
    return (
        <html lang="vi" suppressHydrationWarning>
            <head>
                <link rel="preconnect" href="https://fonts.googleapis.com" />
                <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
                <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700;800;900&display=swap" rel="stylesheet" />
                <script dangerouslySetInnerHTML={{
                    __html: `
                    (function() {
                        var theme = localStorage.getItem('app-theme') || 'dark';
                        document.documentElement.setAttribute('data-theme', theme);
                    })();
                `}} />
            </head>
            <body className="font-body">
                {children}
                <TelegramChat />
                <PopupDialog />
                <Toaster
                    position="top-right"
                    toastOptions={{
                        duration: 4000,
                        style: {
                            background: '#333',
                            color: '#fff',
                        },
                    }}
                />
            </body>
        </html>
    );
}
