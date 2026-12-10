"use client";

import { createContext, useCallback, useContext, useEffect, useRef, useState } from "react";
import { usePathname, useRouter } from "next/navigation";
import type { Destination, Point } from "@/lib/flight2d";

const FLIGHT_DURATION = 0.75; // seconds
const CLOSE_MS = 300;
const ROUTES: Record<Destination, string> = { home: "/", stage: "/stage/" };

type Flight = { to: Destination; phase: "in" | "landing" | "out"; key: number; cx?: number; cy?: number };

const FlightContext = createContext<(to: Destination) => void>(() => {});
export const useFly = () => useContext(FlightContext);

const loadFlight = () => import("@/lib/flight2d");
const norm = (p: string) => p.replace(/\/+$/, "") || "/";

export default function FlightProvider({ children }: { children: React.ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [flight, setFlight] = useState<Flight | null>(null);
  const hostRef = useRef<HTMLDivElement>(null);
  const stopRef = useRef<(() => void) | null>(null);
  const timers = useRef<number[]>([]);

  useEffect(() => {
    // Warm up both the flight module and the routes so the transition is instant.
    loadFlight().catch(() => {});
    router.prefetch(ROUTES.home);
    router.prefetch(ROUTES.stage);
    const t = timers.current;
    return () => {
      t.forEach(clearTimeout);
      stopRef.current?.();
    };
  }, [router]);

  const fly = useCallback(
    (to: Destination) => {
      if (flight) return;
      if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
        router.push(ROUTES[to]);
        return;
      }
      setFlight({ to, phase: "in", key: Date.now() });
    },
    [flight, router],
  );

  // Phase "in": open the overlay and play the flight.
  useEffect(() => {
    if (!flight || flight.phase !== "in") return;
    let cancelled = false;
    const key = flight.key;
    const arrive = (pt: Point) => {
      if (cancelled) return;
      setFlight((f) => (f && f.key === key ? { ...f, phase: "landing", cx: Math.round(pt.x), cy: Math.round(pt.y) } : f));
      router.push(ROUTES[flight.to], { scroll: false });
    };
    const center = () => ({ x: innerWidth / 2, y: innerHeight / 2 });

    loadFlight()
      .then((m) => {
        if (cancelled) return;
        const host = hostRef.current;
        if (!host) throw new Error("no host");
        stopRef.current = m.play({ host, to: flight.to, duration: FLIGHT_DURATION, onArrive: arrive });
      })
      .catch(() => {
        if (!cancelled) timers.current.push(window.setTimeout(() => arrive(center()), 900));
      });
    return () => {
      cancelled = true;
    };
  }, [flight, router]);

  // Phase "landing": wait until the new page is rendered, then close the overlay on the landing point.
  useEffect(() => {
    if (!flight || flight.phase !== "landing") return;
    const reveal = () => {
      if (flight.to === "home") {
        document.getElementById("parcours")?.scrollIntoView({ behavior: "instant", block: "start" });
      } else {
        window.scrollTo({ top: 0, behavior: "instant" });
      }
      setFlight((f) => (f && f.key === flight.key ? { ...f, phase: "out" } : f));
    };
    if (norm(pathname) === norm(ROUTES[flight.to])) {
      reveal();
      return;
    }
    const fallback = window.setTimeout(reveal, 2000);
    return () => clearTimeout(fallback);
  }, [flight, pathname]);

  // Phase "out": tear down once the closing circle is done.
  useEffect(() => {
    if (!flight || flight.phase !== "out") return;
    const t = window.setTimeout(() => {
      stopRef.current?.();
      stopRef.current = null;
      setFlight(null);
    }, CLOSE_MS);
    return () => clearTimeout(t);
  }, [flight]);

  return (
    <FlightContext.Provider value={fly}>
      {children}
      {flight && <Overlay flight={flight} hostRef={hostRef} />}
    </FlightContext.Provider>
  );
}

function Cloud({ top, scale, delay, dur }: { top: string; scale: number; delay: number; dur: number }) {
  return (
    <div className="ov-cloud" style={{ top, transform: `scale(${scale})` }}>
      <div style={{ animation: `drift ${dur}s linear ${delay}s infinite both` }}>
        <span style={{ left: 10, top: 26, width: 44, height: 44 }} />
        <span style={{ left: 40, top: 4, width: 62, height: 62 }} />
        <span style={{ left: 84, top: 22, width: 46, height: 46 }} />
        <i />
      </div>
    </div>
  );
}

function Overlay({ flight, hostRef }: { flight: Flight; hostRef: React.RefObject<HTMLDivElement | null> }) {
  const closing = flight.phase === "out";
  const name = `ov-close-${flight.key}`;
  const at = `${flight.cx ?? 0}px ${flight.cy ?? 0}px`;
  return (
    <div
      className="overlay"
      role="presentation"
      style={{
        animation: closing
          ? `${name} .28s cubic-bezier(.65,0,.35,1) both`
          : "ov-in .25s cubic-bezier(.65,0,.35,1) both",
      }}
    >
      {closing && (
        <style>{`@keyframes ${name}{from{clip-path:circle(150vmax at ${at})}to{clip-path:circle(0px at ${at})}}`}</style>
      )}
      <Cloud top="10%" scale={1} delay={-2} dur={14} />
      <Cloud top="78%" scale={0.7} delay={-6} dur={18} />
      <div ref={hostRef} className="ov-host" />
      <div className="ov-label-wrap">
        <div className="ov-label">{flight.to === "stage" ? "Lille → Pontianak" : "Pontianak → Lille"}</div>
      </div>
    </div>
  );
}
