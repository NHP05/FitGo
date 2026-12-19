import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'FitGo Partner Portal | Quản trị Đối tác Phòng Gym & E-Voucher (B2B2C)',
  description:
    'FitGo — “Tập có kỷ luật – Nhận quà mỗi ngày”. Cổng đối tác phòng gym cấp mã B2B2C, theo dõi KPI giữ chân hội viên và đối soát e-voucher.',
  icons: {
    icon: '/assets/fitgo-logo.svg',
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="vi">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link
          rel="preconnect"
          href="https://fonts.gstatic.com"
          crossOrigin="anonymous"
        />
        <link
          href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Montserrat:wght@700;800&display=swap"
          rel="stylesheet"
        />
      </head>
      <body className="min-h-screen bg-slateBg text-slateText font-sans antialiased">
        <a
          href="#main-content"
          className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-50 focus:px-4 focus:py-2 focus:rounded-xl focus:bg-navyFit focus:text-white focus:text-xs focus:font-semibold"
        >
          Chuyển tới nội dung chính
        </a>
        {children}
      </body>
    </html>
  );
}
