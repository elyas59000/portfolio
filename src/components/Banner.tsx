const INK = "#1d1b2e";

function Leaf({ L }: { L: number }) {
  return (
    <path
      d={`M0 0 C ${L * 0.3} ${-L * 0.3}, ${L * 0.75} ${-L * 0.24}, ${L} ${L * 0.2} C ${L * 0.68} ${-L * 0.04}, ${L * 0.3} ${-L * 0.06}, 0 0 Z`}
      fill={INK}
    />
  );
}

function Palm({ bx, by, cx, cy, L, w, d }: { bx: number; by: number; cx: number; cy: number; L: number; w: number; d: number }) {
  const mx = bx + (cx - bx) * 0.15,
    my = by - (by - cy) * 0.55;
  const angs = [-58, -24, 10, 38];
  return (
    <g>
      <path
        d={`M${bx - w} ${by} Q ${mx - w * 0.7} ${my} ${cx - w * 0.4} ${cy} L ${cx + w * 0.4} ${cy} Q ${mx + w * 0.7} ${my} ${bx + w} ${by} Z`}
        fill={INK}
      />
      <g transform={`translate(${cx} ${cy})`}>
        <g style={{ transformOrigin: "0px 0px", animation: `sway ${3.2 + d}s ease-in-out ${-d * 1.7}s infinite` }}>
          {angs.map((a, i) => {
            const len = L * (i === 0 ? 0.78 : i === 3 ? 0.9 : 1);
            return (
              <g key={i}>
                <g transform={`rotate(${a})`}>
                  <Leaf L={len} />
                </g>
                <g transform={`scale(-1,1) rotate(${a + 4})`}>
                  <Leaf L={len * 0.95} />
                </g>
              </g>
            );
          })}
          <circle cx={-6} cy={9} r={7} fill={INK} />
          <circle cx={7} cy={11} r={7} fill={INK} />
          <circle cx={1} cy={16} r={6} fill={INK} />
        </g>
      </g>
    </g>
  );
}

function Cloud({ x, y, sc, dur, delay }: { x: number; y: number; sc: number; dur: number; delay: number }) {
  return (
    <g style={{ animation: `bn-drift ${dur}s linear ${delay}s infinite` }}>
      <g transform={`translate(${x} ${y}) scale(${sc})`} fill="#fff3e2" opacity={0.75}>
        <ellipse cx={0} cy={0} rx={70} ry={14} />
        <ellipse cx={-18} cy={-10} rx={32} ry={16} />
        <ellipse cx={16} cy={-14} rx={26} ry={16} />
      </g>
    </g>
  );
}

function Bird({ x, y, d }: { x: number; y: number; d: number }) {
  return (
    <g transform={`translate(${x} ${y})`}>
      <path
        d="M0 0 q 7 -7 14 0 q 7 -7 14 0"
        fill="none"
        stroke={INK}
        strokeWidth={2.5}
        strokeLinecap="round"
        style={{ animation: `bn-bird ${6 + d}s ease-in-out ${-d}s infinite alternate` }}
      />
    </g>
  );
}

function Wave({ y, x0, w, d }: { y: number; x0: number; w: number; d: number }) {
  return (
    <path
      d={`M${x0} ${y} q 10 -5 20 0 t 20 0 t 20 0 t 20 0`}
      transform={`scale(${w / 80} 1)`}
      fill="none"
      stroke="#fff3e2"
      strokeWidth={2}
      strokeLinecap="round"
      opacity={0.6}
      style={{ animation: `bn-wave ${3 + d}s ease-in-out ${-d}s infinite alternate` }}
    />
  );
}

/** Notion-style cover: cartoon palm trees in front of a sunset over the sea. */
export default function Banner() {
  const sun = "oklch(0.88 0.13 88)";
  return (
    <div className="banner" aria-hidden="true">
      <svg width="100%" height="100%" viewBox="0 0 1440 260" preserveAspectRatio="xMidYMax slice">
        <defs>
          <linearGradient id="bnSky" x1={0} y1={0} x2={0} y2={1}>
            <stop offset={0} stopColor="oklch(0.66 0.15 35)" />
            <stop offset={0.6} stopColor="oklch(0.79 0.13 55)" />
            <stop offset={1} stopColor="oklch(0.9 0.08 80)" />
          </linearGradient>
          <clipPath id="bnSun">
            <rect x={0} y={0} width={1440} height={140} />
            <rect x={0} y={146} width={1440} height={16} />
            <rect x={0} y={168} width={1440} height={11} />
            <rect x={0} y={185} width={1440} height={7} />
          </clipPath>
        </defs>
        <rect x={0} y={0} width={1440} height={260} fill="url(#bnSky)" />
        <Cloud x={200} y={60} sc={1} dur={70} delay={-20} />
        <Cloud x={700} y={40} sc={0.7} dur={90} delay={-60} />
        <circle cx={900} cy={196} r={108} fill={sun} clipPath="url(#bnSun)" />
        <Bird x={560} y={70} d={0} />
        <Bird x={600} y={92} d={1.5} />
        <Bird x={1080} y={56} d={0.8} />
        <rect x={0} y={196} width={1440} height={64} fill="oklch(0.55 0.1 215)" />
        <rect x={840} y={206} width={120} height={4} rx={2} fill={sun} opacity={0.8} />
        <rect x={860} y={218} width={80} height={4} rx={2} fill={sun} opacity={0.6} />
        <rect x={878} y={230} width={44} height={4} rx={2} fill={sun} opacity={0.4} />
        <g>
          <Wave y={214} x0={560} w={80} d={0} />
          <Wave y={234} x0={680} w={80} d={1.2} />
          <Wave y={222} x0={1060} w={80} d={0.6} />
          <Wave y={244} x0={1180} w={80} d={1.8} />
        </g>
        <path d="M0 260 L0 222 Q 170 196 380 230 Q 430 240 450 260 Z" fill={INK} />
        <path d="M1440 260 L1440 214 Q 1310 200 1190 236 Q 1160 248 1150 260 Z" fill={INK} />
        <Palm bx={170} by={236} cx={250} cy={72} L={140} w={11} d={0} />
        <Palm bx={335} by={244} cx={306} cy={128} L={94} w={8} d={0.9} />
        <Palm bx={1330} by={230} cx={1252} cy={88} L={126} w={10} d={0.5} />
      </svg>
    </div>
  );
}
