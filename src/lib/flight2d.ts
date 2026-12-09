import { geoArea, geoDistance, geoInterpolate, geoOrthographic, geoPath } from "d3-geo";
import type { GeoPermissibleObjects } from "d3-geo";
import { feature } from "topojson-client";
import type { GeometryCollection, Topology } from "topojson-specification";
import landTopo from "world-atlas/land-110m.json";

const NS = "http://www.w3.org/2000/svg";
const INK = "#1d1b2e",
  CREAM = "#fffaf1",
  ORANGE = "#e06b3c",
  SEA = "#4cb3c9",
  LAND = "#93d06a",
  GOLD = "#f2c54b",
  GLASS = "#5bb3c6";

type LonLat = [number, number];
const LILLE: LonLat = [3.06, 50.63];
const PONTIANAK: LonLat = [109.33, -0.03];

export type Destination = "stage" | "home";
export type Point = { x: number; y: number };

/** Land polygons, with tiny islands dropped for a simpler cartoon look. */
let cartoonLand: GeoPermissibleObjects | null = null;
function getLand() {
  if (cartoonLand) return cartoonLand;
  const topo = landTopo as unknown as Topology<{ land: GeometryCollection }>;
  const land = feature(topo, topo.objects.land);
  const polys: GeoJSON.Position[][][] = [];
  for (const f of land.features) {
    const gm = f.geometry;
    if (!gm) continue;
    const list = gm.type === "Polygon" ? [gm.coordinates] : gm.type === "MultiPolygon" ? gm.coordinates : [];
    for (const p of list) if (geoArea({ type: "Polygon", coordinates: p }) > 0.0006) polys.push(p);
  }
  cartoonLand = { type: "MultiPolygon", coordinates: polys };
  return cartoonLand;
}

const el = (tag: string, attrs: Record<string, string | number> = {}, parent?: Element) => {
  const n = document.createElementNS(NS, tag);
  for (const k in attrs) n.setAttribute(k, String(attrs[k]));
  if (parent) parent.appendChild(n);
  return n;
};

function makeFlag(kind: "fr" | "id", parent: Element) {
  const g = el("g", {}, parent);
  el("ellipse", { cx: 0, cy: 0, rx: 10, ry: 4, fill: INK }, g);
  el("rect", { x: -2.5, y: -58, width: 5, height: 58, rx: 2, fill: CREAM, stroke: INK, "stroke-width": 2.5 }, g);
  el("circle", { cx: 0, cy: -61, r: 5.5, fill: GOLD, stroke: INK, "stroke-width": 2.5 }, g);
  const cloth = el("g", {}, g);
  const w = 42,
    h = 28,
    x = 3,
    y = -56;
  if (kind === "id") {
    el("rect", { x, y, width: w, height: h / 2, fill: "#d8342f" }, cloth);
    el("rect", { x, y: y + h / 2, width: w, height: h / 2, fill: CREAM }, cloth);
  } else {
    ["#2f4fb0", CREAM, "#d8342f"].forEach((c, i) =>
      el("rect", { x: x + (i * w) / 3, y, width: w / 3 + 0.5, height: h, fill: c }, cloth),
    );
  }
  el("rect", { x, y, width: w, height: h, rx: 2, fill: "none", stroke: INK, "stroke-width": 2.5 }, cloth);
  return { g, cloth };
}

function makePlane(parent: Element) {
  const g = el("g", {}, parent);
  const sw = { stroke: INK, "stroke-width": 2.5, "stroke-linejoin": "round" };
  el("path", { d: "M -26 0 L -31 -14 Q -33 -17 -37 -15 L -36 0 L -37 15 Q -33 17 -31 14 Z", fill: ORANGE, ...sw }, g);
  el("path", { d: "M 10 0 L -4 -36 Q -7 -40 -13 -38 L -12 0 L -13 38 Q -7 40 -4 36 Z", fill: ORANGE, ...sw }, g);
  el("path", { d: "M 33 0 Q 30 -9 14 -9 L -30 -5 Q -39 -4 -39 0 Q -39 4 -30 5 L 14 9 Q 30 9 33 0 Z", fill: CREAM, ...sw }, g);
  el("rect", { x: -14, y: -7.4, width: 6, height: 14.8, fill: ORANGE }, g);
  el("ellipse", { cx: 18, cy: 0, rx: 7, ry: 5, fill: GLASS, ...sw, "stroke-width": 2 }, g);
  el("rect", { x: -38, y: -1.5, width: 12, height: 3, rx: 1.5, fill: INK }, g);
  const prop = el("ellipse", { cx: 36, cy: 0, rx: 2.5, ry: 15, fill: INK, opacity: 0.45 }, g);
  el("circle", { cx: 35, cy: 0, r: 4, fill: ORANGE, ...sw, "stroke-width": 2 }, g);
  return { g, prop, nose: 39 };
}

/**
 * Plays the cartoon flight inside `host`: the globe spins along the real
 * Lille ⇄ Pontianak great-circle route while a top-down plane flies it.
 * Calls `onArrive` (viewport coords of the destination flag) when the plane lands.
 * Returns a cleanup function.
 */
export function play({
  host,
  to,
  duration = 1.5,
  onArrive,
}: {
  host: HTMLElement;
  to: Destination;
  duration?: number;
  onArrive?: (p: Point) => void;
}) {
  const land = getLand();
  const W = host.clientWidth || innerWidth,
    H = host.clientHeight || innerHeight;
  const R = Math.min(W, H) * 0.37,
    cx = W / 2,
    cy = H / 2 - 16;

  const svg = el("svg", { width: "100%", height: "100%", viewBox: `0 0 ${W} ${H}`, "aria-hidden": "true" });
  (svg as SVGSVGElement).style.cssText = "position:absolute;inset:0;display:block;overflow:visible";
  const defs = el("defs", {}, svg);
  const clipId = "fl-clip-" + Math.random().toString(36).slice(2, 8);
  const clip = el("clipPath", { id: clipId }, defs);
  el("circle", { cx, cy, r: R }, clip);
  const circ = (x: number, y: number, r: number) =>
    `M ${x - r} ${y} a ${r} ${r} 0 1 0 ${2 * r} 0 a ${r} ${r} 0 1 0 ${-2 * r} 0 Z`;

  el("circle", { cx: cx + 12, cy: cy + 14, r: R + 2, fill: INK }, svg);
  const ocean = el("path", { fill: SEA }, svg);
  const inner = el("g", { "clip-path": `url(#${clipId})` }, svg);
  const landP = el(
    "path",
    { fill: LAND, stroke: INK, "stroke-width": 3, "stroke-linejoin": "round", "stroke-linecap": "round" },
    inner,
  );
  el(
    "path",
    {
      d: circ(cx, cy, R + 4) + " " + circ(cx - R * 0.13, cy - R * 0.13, R * 0.97),
      fill: INK,
      opacity: 0.16,
      "fill-rule": "evenodd",
    },
    inner,
  );
  el("circle", { cx, cy, r: R, fill: "none", stroke: INK, "stroke-width": 5 }, svg);

  const toStage = to === "stage";
  const A = toStage ? LILLE : PONTIANAK,
    B = toStage ? PONTIANAK : LILLE;
  const fA = makeFlag(toStage ? "fr" : "id", svg);
  const fB = makeFlag(toStage ? "id" : "fr", svg);
  const shadow = el("ellipse", { rx: 30, ry: 9, fill: INK, opacity: 0.22 }, svg);
  const plane = makePlane(svg);
  host.appendChild(svg);

  const proj = geoOrthographic().scale(R).translate([cx, cy]).clipAngle(90).precision(0.5);
  const path = geoPath(proj);
  const route = geoInterpolate(A, B);
  const omega = geoDistance(A, B);
  const s0 = 50 / R / omega,
    s1 = 1 - (plane.nose + 3) / R / omega;

  const visible = (p: LonLat, c: LonLat) =>
    Math.max(0, Math.min(1, (Math.PI / 2 - geoDistance(p, c)) / 0.12));
  const xy = (p: LonLat) => proj(p) ?? [cx, cy];
  const placeFlag = (f: ReturnType<typeof makeFlag>, p: LonLat, c: LonLat, now: number, phase: number) => {
    const [x, y] = xy(p),
      o = visible(p, c);
    f.g.setAttribute("transform", `translate(${x.toFixed(1)} ${y.toFixed(1)})`);
    f.g.setAttribute("opacity", o.toFixed(2));
    f.cloth.setAttribute(
      "transform",
      `translate(3 -56) skewY(${(Math.sin(now / 160 + phase) * 4).toFixed(2)}) translate(-3 56)`,
    );
  };

  const pre = 220,
    fly = Math.max(500, duration * 1000);
  let raf = 0,
    arrived = false;
  const t0 = performance.now();
  const frame = (now: number) => {
    const t = Math.min(1, Math.max(0, (now - t0 - pre) / fly));
    const e = 0.4 * t + 0.6 * (0.5 - 0.5 * Math.cos(Math.PI * t));
    const c = route(0.1 + 0.8 * e);
    proj.rotate([-c[0], -c[1]]);
    ocean.setAttribute("d", path({ type: "Sphere" }) ?? "");
    landP.setAttribute("d", path(land) ?? "");
    placeFlag(fA, A, c, now, 0);
    placeFlag(fB, B, c, now, 1.7);

    const s = s0 + (s1 - s0) * e,
      u = (s - s0) / (s1 - s0);
    const gp = xy(route(s)),
      ga = xy(route(Math.max(0, s - 0.004))),
      gb = xy(route(Math.min(1, s + 0.004)));
    const head = (Math.atan2(gb[1] - ga[1], gb[0] - ga[0]) * 180) / Math.PI;
    const alt = Math.sin(Math.PI * u),
      lift = 48 * alt,
      sc = 1 + 0.35 * alt;
    plane.g.setAttribute(
      "transform",
      `translate(${gp[0].toFixed(1)} ${(gp[1] - lift).toFixed(1)}) rotate(${head.toFixed(1)}) scale(${sc.toFixed(3)})`,
    );
    shadow.setAttribute(
      "transform",
      `translate(${gp[0].toFixed(1)} ${gp[1].toFixed(1)}) rotate(${head.toFixed(1)}) scale(${(1 - 0.35 * alt).toFixed(3)})`,
    );
    shadow.setAttribute("opacity", (0.25 - 0.1 * alt).toFixed(2));
    plane.prop.setAttribute("ry", (4 + Math.abs(Math.sin(now / 25)) * 12).toFixed(1));

    if (t >= 1 && !arrived) {
      arrived = true;
      const b = xy(B),
        r = host.getBoundingClientRect();
      onArrive?.({ x: r.left + (b[0] * r.width) / W, y: r.top + (b[1] * r.height) / H });
    }
    raf = requestAnimationFrame(frame);
  };
  raf = requestAnimationFrame(frame);

  return () => {
    cancelAnimationFrame(raf);
    svg.remove();
  };
}
