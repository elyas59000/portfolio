"use client";

import { useFly } from "./FlightProvider";
import type { Destination } from "@/lib/flight2d";

export default function FlyButton({
  to,
  className,
  children,
  label,
}: {
  to: Destination;
  className?: string;
  children: React.ReactNode;
  label?: string;
}) {
  const fly = useFly();
  return (
    <button type="button" className={className} onClick={() => fly(to)} aria-label={label}>
      {children}
    </button>
  );
}
