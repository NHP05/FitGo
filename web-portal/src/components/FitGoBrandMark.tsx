'use client';

interface FitGoBrandMarkProps {
  size?: 'sm' | 'md';
}

/**
 * Vector FitGo emblem matching the brand identity on dark surfaces
 * (Deep Navy frame, Emerald F, Energetic Orange checkmark, Mint AI joint dot).
 */
export function FitGoBrandMark({ size = 'md' }: FitGoBrandMarkProps) {
  const boxClass =
    size === 'sm'
      ? 'w-9 h-9 rounded-xl'
      : 'w-10 h-10 rounded-xl';
  const svgSize = size === 'sm' ? 23 : 26;

  return (
    <div
      className={`fitgo-brand-mark ${boxClass} bg-slate-900 border border-slate-700 flex items-center justify-center shadow-inner shrink-0`}
      aria-hidden="true"
    >
      <svg
        width={svgSize}
        height={svgSize}
        viewBox="0 0 120 120"
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
      >
        <path
          d="M32 94V34C32 26.268 38.268 20 46 20H88L78 36H50V52H76L66 68H50V94H32Z"
          fill="#10B981"
        />
        <path
          d="M64 78L78 92L106 54L93 45L76 69L71 64L64 78Z"
          fill="#F97316"
        />
        <circle cx="98" cy="28" r="7" fill="#34D399" />
      </svg>
    </div>
  );
}
