'use client';

import { AlertCircle, CheckCircle2, Info, X } from 'lucide-react';
import { ToastItem } from '@/types/portal';

interface ToastContainerProps {
  toasts: ToastItem[];
  onDismiss: (id: string) => void;
}

export function ToastContainer({ toasts, onDismiss }: ToastContainerProps) {
  return (
    <div
      aria-live="polite"
      aria-atomic="true"
      className="fixed bottom-5 right-5 z-50 flex flex-col gap-2 max-w-sm w-full px-4 sm:px-0 pointer-events-none"
    >
      {toasts.map((toast) => {
        const borderClass =
          toast.tone === 'warning'
            ? 'border-orangeFit'
            : toast.tone === 'info'
              ? 'border-sky-400'
              : 'border-emeraldFit';

        return (
          <div
            key={toast.id}
            className={`toast-enter pointer-events-auto bg-navyFit text-white px-4 py-3 rounded-2xl shadow-xl border-l-4 ${borderClass} flex items-start justify-between gap-3`}
          >
            <div className="flex items-start gap-2.5 min-w-0">
              {toast.tone === 'warning' ? (
                <AlertCircle className="w-4 h-4 text-orangeFit shrink-0 mt-0.5" aria-hidden="true" />
              ) : toast.tone === 'info' ? (
                <Info className="w-4 h-4 text-sky-400 shrink-0 mt-0.5" aria-hidden="true" />
              ) : (
                <CheckCircle2 className="w-4 h-4 text-emeraldFit shrink-0 mt-0.5" aria-hidden="true" />
              )}
              <div className="min-w-0">
                <div className="font-heading font-bold text-xs">{toast.title}</div>
                <div className="text-[11px] text-slate-300 mt-0.5 break-words">
                  {toast.message}
                </div>
              </div>
            </div>
            <button
              type="button"
              onClick={() => onDismiss(toast.id)}
              aria-label="Đóng thông báo"
              className="text-slate-400 hover:text-white p-0.5 rounded focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emeraldFit"
            >
              <X className="w-3.5 h-3.5" aria-hidden="true" />
            </button>
          </div>
        );
      })}
    </div>
  );
}
