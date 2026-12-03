import type { Metadata } from 'next';
import { Inter, Montserrat } from 'next/font/google';
import './globals.css';

const inter = Inter({
  subsets: ['latin', 'vietnamese'],
  weight: ['400', '500', '600', '700'],
  variable: '--font-inter',
  display: 'swap',
});

const montserrat = Montserrat({
  subsets: ['latin', 'vietnamese'],
  weight: ['700', '800'],
  variable: '--font-montserrat',
  display: 'swap',
});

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
    <html lang="vi" className={`${inter.variable} ${montserrat.variable}`}>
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
