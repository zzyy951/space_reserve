<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>活动室预约看板</title>
<style>
  @import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&family=JetBrains+Mono:wght@400;500;600&display=swap');

  :root {
    --bg: #f5f6f8;
    --surface: #ffffff;
    --surface-hover: #f8f9fb;
    --fg: #111827;
    --fg-secondary: #6b7280;
    --muted: #9ca3af;
    --border: #e5e7eb;
    --border-light: #f0f1f3;
    --accent: #3b82f6;
    --accent-light: #eff6ff;
    --accent-glow: rgba(59, 130, 246, 0.15);
    --blue: #3b82f6;
    --blue-bg: #eff6ff;
    --blue-border: #bfdbfe;
    --green: #10b981;
    --green-bg: #ecfdf5;
    --green-border: #a7f3d0;
    --amber: #f59e0b;
    --amber-bg: #fffbeb;
    --amber-border: #fde68a;
    --red: #ef4444;
    --red-bg: #fef2f2;
    --red-border: #fecaca;
    --purple: #8b5cf6;
    --purple-bg: #f5f3ff;
    --purple-border: #ddd6fe;
    --pink: #ec4899;
    --cyan: #06b6d4;
    --shadow-sm: 0 1px 2px rgba(0,0,0,0.04);
    --shadow-md: 0 4px 12px rgba(0,0,0,0.06);
    --shadow-lg: 0 8px 24px rgba(0,0,0,0.08);
    --font-display: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', system-ui, sans-serif;
    --font-body: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', system-ui, sans-serif;
    --font-mono: 'JetBrains Mono', ui-monospace, 'SF Mono', Menlo, monospace;
  }

  *, *::before, *::after { margin: 0; padding: 0; box-sizing: border-box; }

  html, body {
    width: 100%; height: 100%;
    font-family: var(--font-body);
    background: var(--bg);
    color: var(--fg);
    overflow: hidden;
    -webkit-font-smoothing: antialiased;
  }

  body {
    display: flex;
    flex-direction: column;
    padding: 1vh 1.2vw;
    gap: 0.8vh;
  }

  /* ─── HEADER ─── */
  .header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    flex-shrink: 0;
    padding: 1vh 1.4vw;
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 14px;
    box-shadow: var(--shadow-sm);
  }

  .header-left {
    display: flex;
    align-items: center;
    gap: 1.8vw;
  }

  .logo {
    display: flex;
    align-items: center;
    gap: 0.6vw;
    font-family: var(--font-display);
    font-size: clamp(22px, 1.6vw, 32px);
    font-weight: 800;
    letter-spacing: -0.03em;
    color: var(--fg);
  }

  .logo-icon {
    width: clamp(32px, 2.2vw, 44px);
    height: clamp(32px, 2.2vw, 44px);
    background: linear-gradient(135deg, var(--blue), var(--purple));
    border-radius: 10px;
    display: flex;
    align-items: center;
    justify-content: center;
    color: #fff;
    font-size: clamp(16px, 1.1vw, 22px);
    box-shadow: 0 2px 8px rgba(59,130,246,0.25);
  }

  .logo-accent { color: var(--blue); }

  .status-cluster {
    display: flex;
    align-items: center;
    gap: 0.8vw;
    padding: 0.6vh 1vw;
    background: var(--green-bg);
    border: 1px solid var(--green-border);
    border-radius: 10px;
  }

  .status-dot {
    width: 0.5vw; height: 0.5vw;
    min-width: 8px; min-height: 8px;
    border-radius: 50%;
    background: var(--green);
    box-shadow: 0 0 6px var(--green);
    animation: pulse 2.5s ease-in-out infinite;
  }

  @keyframes pulse {
    0%, 100% { opacity: 1; box-shadow: 0 0 6px var(--green); }
    50% { opacity: 0.5; box-shadow: 0 0 2px var(--green); }
  }

  .status-text {
    font-size: clamp(12px, 0.75vw, 15px);
    color: #065f46;
    font-weight: 600;
  }

  .refresh-ring {
    width: 1.6vw; height: 1.6vw;
    min-width: 22px; min-height: 22px;
  }

  .refresh-ring circle { fill: none; stroke-width: 2.5; }
  .refresh-ring .ring-bg { stroke: var(--green-border); }
  .refresh-ring .ring-fg {
    stroke: var(--green);
    stroke-linecap: round;
    transform: rotate(-90deg);
    transform-origin: center;
    transition: stroke-dashoffset 1s linear;
  }

  .header-right {
    display: flex;
    align-items: center;
    gap: 1.5vw;
  }

  .time-block {
    display: flex;
    align-items: center;
    gap: 0.5vw;
    padding: 0.5vh 0.8vw;
    background: var(--bg);
    border: 1px solid var(--border);
    border-radius: 10px;
  }

  .time-block .tb-icon {
    font-size: clamp(14px, 1vw, 20px);
    opacity: 0.5;
  }

  .time-block .tb-content { display: flex; flex-direction: column; }

  .time-block .label {
    font-size: clamp(9px, 0.55vw, 11px);
    color: var(--muted);
    text-transform: uppercase;
    letter-spacing: 0.08em;
    font-weight: 600;
  }

  .time-block .value {
    font-family: var(--font-mono);
    font-size: clamp(14px, 1vw, 20px);
    font-weight: 600;
    font-variant-numeric: tabular-nums;
    color: var(--fg);
  }

  .time-block .value.dim { color: var(--fg-secondary); }

  /* ─── MAIN LAYOUT (timeline + sidebar) ─── */
  .main-layout {
    flex: 1;
    display: flex;
    gap: 1vw;
    min-height: 0;
    transition: gap 0.3s ease;
  }

  /* ─── TIMELINE AREA ─── */
  .timeline-container {
    flex: 1;
    display: flex;
    flex-direction: column;
    gap: 1.2vh;
    min-height: 0;
    overflow-y: auto;
    padding-right: 0.3vw;
    transition: all 0.3s ease;
  }

  .timeline-container::-webkit-scrollbar { width: 5px; }
  .timeline-container::-webkit-scrollbar-track { background: transparent; }
  .timeline-container::-webkit-scrollbar-thumb { background: var(--border); border-radius: 3px; }

  .area-group {
    display: flex;
    flex-direction: column;
    gap: 0.3vh;
  }

  .area-title-bar {
    display: flex;
    align-items: center;
    gap: 0.8vw;
    padding: 0.4vh 0;
    position: sticky;
    top: 0;
    z-index: 5;
    background: var(--bg);
  }

  .area-icon {
    width: 2.2vw; height: 2.2vw;
    min-width: 32px; min-height: 32px;
    border-radius: 10px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: clamp(14px, 1.1vw, 22px);
    box-shadow: var(--shadow-sm);
  }

  .area-icon.pp { background: var(--green-bg); border: 1px solid var(--green-border); }
  .area-icon.bq { background: var(--purple-bg); border: 1px solid var(--purple-border); }

  .area-name {
    font-family: var(--font-display);
    font-size: clamp(16px, 1.15vw, 22px);
    font-weight: 700;
    letter-spacing: -0.01em;
  }

  .area-meta {
    font-size: clamp(11px, 0.65vw, 13px);
    color: var(--muted);
    font-family: var(--font-mono);
    background: var(--bg);
    border: 1px solid var(--border);
    padding: 0.2vh 0.5vw;
    border-radius: 6px;
  }

  /* ─── TIMELINE CHART ─── */
  .timeline-chart {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 12px;
    overflow: hidden;
    box-shadow: var(--shadow-sm);
  }

  .time-ruler {
    display: flex;
    height: 3vh;
    min-height: 26px;
    border-bottom: 1px solid var(--border);
    flex-shrink: 0;
    background: var(--bg);
  }

  .time-ruler .label-col {
    width: 8vw;
    min-width: 100px;
    flex-shrink: 0;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: clamp(10px, 0.6vw, 12px);
    color: var(--muted);
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.08em;
    border-right: 1px solid var(--border);
    gap: 0.3vw;
  }

  .time-ruler .ruler-track {
    flex: 1;
    position: relative;
    display: flex;
  }

  .time-tick {
    position: absolute;
    top: 0;
    bottom: 0;
    display: flex;
    align-items: flex-start;
    justify-content: center;
    padding-top: 0.5vh;
    font-size: clamp(10px, 0.6vw, 12px);
    font-family: var(--font-mono);
    font-weight: 600;
    color: var(--fg-secondary);
    font-variant-numeric: tabular-nums;
    transform: translateX(-50%);
    z-index: 5;
    pointer-events: none;
    border-left: 1px solid var(--border-light);
  }

  .time-tick::after {
    display: none;
  }

  .time-tick.current-hour {
    color: var(--blue);
    font-weight: 800;
    border-left-color: rgba(59, 130, 246, 0.3);
  }

  .venue-track {
    display: flex;
    min-height: 5.5vh;
    border-bottom: 1px solid var(--border-light);
  }

  .venue-track:last-child { border-bottom: none; }

  .venue-label {
    width: 8vw;
    min-width: 100px;
    flex-shrink: 0;
    display: flex;
    align-items: center;
    gap: 0.5vw;
    padding: 0 0.8vw;
    border-right: 1px solid var(--border);
    font-size: clamp(12px, 0.8vw, 16px);
    font-weight: 600;
    color: var(--fg);
  }

  .venue-dot {
    width: 0.4vw; height: 0.4vw;
    min-width: 7px; min-height: 7px;
    border-radius: 50%;
    flex-shrink: 0;
    box-shadow: 0 0 4px rgba(0,0,0,0.1);
  }

  .venue-dot.pp { background: var(--green); }
  .venue-dot.bq { background: var(--purple); }

  .venue-name { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }

  .venue-timeline {
    flex: 1;
    position: relative;
    padding: 0.6vh 0;
  }

  /* Shared wrapper for ruler-track + venue tracks — ensures now-line, ticks, and gridlines share the same coordinate system */
  .track-wrapper {
    flex: 1;
    display: grid;
    grid-template-rows: auto 1fr;
    position: relative;
    min-height: 0;
  }

  .track-wrapper .time-ruler {
    grid-row: 1;
    z-index: 3;
  }

  .track-venue-area {
    grid-row: 2;
    display: flex;
    flex-direction: column;
    min-height: 0;
    position: relative;
  }

  /* ─── BOOKING BLOCKS ─── */
  .booking-block {
    position: absolute;
    top: 0.6vh; bottom: 0.6vh;
    border-radius: 8px;
    overflow: hidden;
    z-index: 3;
    transition: transform 0.15s ease, box-shadow 0.2s ease;
  }

  .booking-block:hover {
    transform: scaleY(1.08);
    z-index: 10;
  }

  .booking-block.booked {
    background: linear-gradient(135deg, #fff7ed, #ffedd5);
    border: 1.5px solid var(--amber-border);
    box-shadow: 0 2px 8px rgba(245,158,11,0.1);
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 0 0.4vw;
  }

  .booking-block.booked:hover {
    box-shadow: 0 4px 16px rgba(245,158,11,0.2);
    border-color: var(--amber);
  }

  .booking-content {
    display: flex;
    align-items: center;
    gap: 0.4vw;
    width: 100%;
    overflow: hidden;
    white-space: nowrap;
  }

  .booking-avatar {
    width: 1.4vw; height: 1.4vw;
    min-width: 22px; min-height: 22px;
    border-radius: 50%;
    background: linear-gradient(135deg, var(--amber), #f97316);
    color: #fff;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: clamp(10px, 0.55vw, 12px);
    font-weight: 700;
    flex-shrink: 0;
    box-shadow: 0 2px 4px rgba(245,158,11,0.3);
  }

  .booking-details {
    display: flex;
    flex-direction: column;
    gap: 0.1vh;
    overflow: hidden;
    flex: 1;
    min-width: 0;
  }

  .booking-top-row {
    display: flex;
    align-items: center;
    gap: 0.3vw;
    overflow: hidden;
  }

  .booking-name {
    font-size: clamp(11px, 0.68vw, 14px);
    font-weight: 700;
    color: #92400e;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
    flex-shrink: 1;
  }

  .booking-legend-dot {
    width: 0.35vw; height: 0.35vw;
    min-width: 5px; min-height: 5px;
    border-radius: 50%;
    background: var(--amber);
    flex-shrink: 0;
    box-shadow: 0 0 3px rgba(245,158,11,0.4);
  }

  .booking-bottom-row {
    display: flex;
    align-items: center;
    gap: 0.3vw;
    font-size: clamp(9px, 0.5vw, 11px);
    color: var(--fg-secondary);
    overflow: hidden;
  }

  .booking-phone {
    font-family: var(--font-mono);
    font-size: clamp(9px, 0.5vw, 11px);
    color: var(--muted);
    white-space: nowrap;
    flex-shrink: 0;
  }

  .booking-time-range {
    font-size: clamp(8px, 0.48vw, 10px);
    font-family: var(--font-mono);
    font-weight: 600;
    color: #b45309;
    background: rgba(245,158,11,0.1);
    padding: 0.1vh 0.3vw;
    border-radius: 4px;
    white-space: nowrap;
    flex-shrink: 0;
  }

  /* ─── FREE SLOTS (line-based, not boxes) ─── */
  .free-marker {
    position: absolute;
    top: 0.6vh; bottom: 0.6vh;
    z-index: 2;
    pointer-events: none;
    display: flex;
    align-items: center;
    justify-content: center;
  }

  /* left and right endpoint dashes */
  .free-marker::before,
  .free-marker::after {
    content: '';
    position: absolute;
    top: 20%;
    bottom: 20%;
    width: 1.5px;
    background: var(--green-border);
    border-radius: 1px;
  }

  .free-marker::before { left: 0; }
  .free-marker::after { right: 0; }

  /* center dashed line */
  .free-marker .free-line {
    position: absolute;
    top: 50%;
    left: 4%;
    right: 4%;
    height: 0;
    border-top: 1.5px dashed var(--green-border);
    transform: translateY(-50%);
    opacity: 0.6;
  }

  /* tiny dot at center */
  .free-marker .free-dot {
    width: 0.3vw; height: 0.3vw;
    min-width: 4px; min-height: 4px;
    border-radius: 50%;
    background: var(--green);
    opacity: 0.5;
    flex-shrink: 0;
    z-index: 1;
  }

  /* Now line — positioned via JS to align with booking blocks in .venue-timeline */
  .now-line {
    position: absolute;
    top: 0;
    bottom: 0;
    width: 2.5px;
    background: var(--blue);
    z-index: 15;
    pointer-events: none;
    box-shadow: 0 0 8px var(--accent-glow), 0 0 16px rgba(59,130,246,0.06);
    border-radius: 2px;
    grid-row: 2;
  }

  .now-label {
    position: absolute;
    left: 0;
    top: 50%;
    transform: translate(-110%, -50%);
    font-size: clamp(9px, 0.55vw, 11px);
    font-family: var(--font-mono);
    font-weight: 700;
    color: #fff;
    background: var(--blue);
    padding: 0.2vh 0.4vw;
    border-radius: 5px;
    white-space: nowrap;
    z-index: 16;
    box-shadow: 0 2px 6px rgba(59,130,246,0.3);
  }

  .past-overlay {
    position: absolute;
    top: 0; bottom: 0; left: 0;
    background: rgba(245, 246, 248, 0.6);
    z-index: 1;
    pointer-events: none;
    transition: width 60s linear;
    grid-row: 2;
  }

  .gridline {
    position: absolute;
    top: 0; bottom: 0;
    width: 1px;
    background: var(--border-light);
    z-index: 0;
    pointer-events: none;
    grid-row: 2;
  }

  /* ─── SIDEBAR TOGGLE BUTTON ─── */
  .sidebar-toggle {
    position: fixed;
    right: 0;
    top: 50%;
    transform: translateY(-50%);
    width: 28px;
    height: 60px;
    background: var(--surface);
    border: 1px solid var(--border);
    border-right: none;
    border-radius: 8px 0 0 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    z-index: 50;
    box-shadow: -2px 0 8px rgba(0,0,0,0.06);
    transition: all 0.3s ease;
    color: var(--fg-secondary);
    font-size: 14px;
  }

  .sidebar-toggle:hover {
    background: var(--accent-light);
    color: var(--blue);
    width: 32px;
  }

  .sidebar-toggle .toggle-arrow {
    transition: transform 0.3s ease;
    font-size: 16px;
  }

  .sidebar-toggle.collapsed .toggle-arrow {
    transform: rotate(180deg);
  }

  /* ─── QR SIDEBAR ─── */
  .qr-sidebar {
    width: 14vw;
    min-width: 200px;
    max-width: 250px;
    flex-shrink: 0;
    display: flex;
    flex-direction: column;
    gap: 0.8vh;
    transition: all 0.3s ease;
    overflow: hidden;
  }

  .qr-sidebar.hidden {
    width: 0;
    min-width: 0;
    max-width: 0;
    opacity: 0;
    pointer-events: none;
  }

  .qr-card {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 14px;
    padding: 1.4vh 1vw;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 1vh;
    box-shadow: var(--shadow-md);
    position: relative;
    overflow: hidden;
  }

  .qr-card::before {
    content: '';
    position: absolute;
    top: 0; left: 0; right: 0;
    height: 4px;
    background: linear-gradient(90deg, var(--blue), var(--purple), var(--pink));
    border-radius: 14px 14px 0 0;
  }

  .qr-header {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.3vh;
    margin-top: 0.3vh;
  }

  .qr-header .qr-icon { font-size: clamp(20px, 1.4vw, 28px); }

  .qr-header .qr-title {
    font-size: clamp(12px, 0.78vw, 15px);
    font-weight: 700;
    color: var(--fg);
    text-align: center;
  }

  .qr-header .qr-subtitle {
    font-size: clamp(9px, 0.55vw, 11px);
    color: var(--muted);
    text-align: center;
    line-height: 1.4;
  }

  .qr-code {
    width: 7vw;
    height: 7vw;
    min-width: 100px;
    min-height: 100px;
    max-width: 160px;
    max-height: 160px;
    background: var(--surface);
    border: 2px solid var(--border);
    border-radius: 10px;
    display: flex;
    align-items: center;
    justify-content: center;
    position: relative;
    overflow: hidden;
  }

  .qr-pattern {
    width: 100%; height: 100%;
    display: grid;
    grid-template-columns: repeat(11, 1fr);
    grid-template-rows: repeat(11, 1fr);
    gap: 1px;
    padding: 8%;
  }

  .qr-cell { border-radius: 1px; }
  .qr-cell.dark { background: var(--fg); }
  .qr-cell.light { background: transparent; }

  .qr-cta {
    width: 100%;
    padding: 0.8vh 0.6vw;
    background: linear-gradient(135deg, var(--blue), var(--purple));
    color: #fff;
    border: none;
    border-radius: 10px;
    font-family: var(--font-body);
    font-size: clamp(11px, 0.7vw, 14px);
    font-weight: 700;
    cursor: pointer;
    transition: all 0.2s ease;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 0.3vw;
    box-shadow: 0 4px 12px rgba(59,130,246,0.25);
  }

  .qr-cta:hover {
    transform: translateY(-1px);
    box-shadow: 0 6px 16px rgba(59,130,246,0.35);
  }

  .qr-hint {
    font-size: clamp(8px, 0.5vw, 10px);
    color: var(--muted);
    text-align: center;
    line-height: 1.4;
  }

  /* Quick info cards */
  .quick-info {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 1.2vh 0.8vw;
    box-shadow: var(--shadow-sm);
  }

  .qi-title {
    font-size: clamp(10px, 0.6vw, 12px);
    font-weight: 700;
    color: var(--fg-secondary);
    text-transform: uppercase;
    letter-spacing: 0.06em;
    margin-bottom: 0.8vh;
    display: flex;
    align-items: center;
    gap: 0.3vw;
  }

  .qi-title .qi-icon { font-size: clamp(11px, 0.7vw, 14px); }

  .qi-list {
    display: flex;
    flex-direction: column;
    gap: 0.4vh;
  }

  .qi-item {
    display: flex;
    align-items: center;
    gap: 0.4vw;
    padding: 0.4vh 0.5vw;
    background: var(--bg);
    border-radius: 8px;
    font-size: clamp(10px, 0.6vw, 12px);
    color: var(--fg-secondary);
  }

  .qi-item .qi-emoji { font-size: clamp(12px, 0.8vw, 16px); }
  .qi-item .qi-text { flex: 1; }

  .qi-item .qi-val {
    font-family: var(--font-mono);
    font-weight: 700;
    color: var(--fg);
    font-size: clamp(10px, 0.6vw, 12px);
  }

  /* ─── FOOTER STATS ─── */
  .footer {
    display: flex;
    align-items: center;
    justify-content: space-between;
    flex-shrink: 0;
    padding: 0.8vh 1.4vw;
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 12px;
    box-shadow: var(--shadow-sm);
  }

  .stats-row {
    display: flex;
    gap: 2vw;
  }

  .stat-item {
    display: flex;
    align-items: center;
    gap: 0.4vw;
  }

  .stat-icon-box {
    width: 2vw; height: 2vw;
    min-width: 28px; min-height: 28px;
    border-radius: 10px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: clamp(13px, 0.9vw, 18px);
  }

  .stat-icon-box.sib-blue { background: var(--blue-bg); border: 1px solid var(--blue-border); }
  .stat-icon-box.sib-green { background: var(--green-bg); border: 1px solid var(--green-border); }
  .stat-icon-box.sib-amber { background: var(--amber-bg); border: 1px solid var(--amber-border); }
  .stat-icon-box.sib-purple { background: var(--purple-bg); border: 1px solid var(--purple-border); }

  .stat-content { display: flex; flex-direction: column; }

  .stat-num {
    font-family: var(--font-mono);
    font-size: clamp(16px, 1.1vw, 22px);
    font-weight: 800;
    font-variant-numeric: tabular-nums;
    line-height: 1;
  }

  .stat-num.c-blue { color: var(--blue); }
  .stat-num.c-green { color: var(--green); }
  .stat-num.c-amber { color: var(--amber); }
  .stat-num.c-purple { color: var(--purple); }

  .stat-label {
    font-size: clamp(9px, 0.55vw, 11px);
    color: var(--muted);
    font-weight: 500;
  }

  .legend-row {
    display: flex;
    gap: 1.2vw;
  }

  .legend-item {
    display: flex;
    align-items: center;
    gap: 0.3vw;
    font-size: clamp(10px, 0.58vw, 12px);
    color: var(--fg-secondary);
    font-weight: 500;
  }

  .legend-swatch {
    width: 0.6vw; height: 0.6vw;
    min-width: 8px; min-height: 8px;
    border-radius: 3px;
  }

  .legend-swatch.sw-booked {
    background: #ffedd5;
    border: 1px solid var(--amber-border);
  }

  .legend-swatch.sw-free {
    width: 0.8vw; min-width: 10px;
    height: 0;
    border-top: 1.5px dashed var(--green-border);
    border-radius: 0;
    background: none;
  }

  .legend-swatch.sw-now {
    background: var(--blue);
    border-radius: 50%;
    box-shadow: 0 0 4px var(--accent-glow);
  }

  /* ─── BOTTOM TOOLBAR ─── */
  .toolbar {
    display: flex;
    align-items: center;
    gap: 1vw;
    flex-shrink: 0;
    padding: 0.8vh 1.2vw;
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 14px;
    box-shadow: var(--shadow-sm);
  }

  .toolbar-group {
    display: flex;
    align-items: center;
    gap: 0.5vw;
  }

  .toolbar-label {
    display: flex;
    align-items: center;
    gap: 0.3vw;
    font-size: clamp(12px, 0.72vw, 14px);
    color: var(--fg-secondary);
    font-weight: 600;
    white-space: nowrap;
  }

  .toolbar-label .tl-icon {
    font-size: clamp(14px, 0.9vw, 18px);
    opacity: 0.6;
  }

  .pill-group {
    display: flex;
    background: var(--bg);
    border-radius: 10px;
    border: 1px solid var(--border);
    overflow: hidden;
    gap: 1px;
  }

  .pill-btn {
    padding: 0.6vh 1vw;
    font-size: clamp(13px, 0.8vw, 16px);
    font-family: var(--font-body);
    font-weight: 600;
    border: none;
    background: transparent;
    color: var(--muted);
    cursor: pointer;
    transition: all 0.15s ease;
    white-space: nowrap;
    display: flex;
    align-items: center;
    gap: 0.3vw;
  }

  .pill-btn .btn-icon { font-size: clamp(13px, 0.82vw, 16px); }

  .pill-btn.active {
    background: var(--blue);
    color: #fff;
    box-shadow: 0 2px 6px rgba(59,130,246,0.3);
  }

  .pill-btn:hover:not(.active) {
    background: var(--blue-bg);
    color: var(--blue);
  }

  .toolbar-divider {
    width: 1px;
    height: 2.4vh;
    background: var(--border);
    flex-shrink: 0;
  }

  .date-strip {
    display: flex;
    gap: 0.3vw;
  }

  .date-chip {
    padding: 0.5vh 0.8vw;
    font-size: clamp(11px, 0.68vw, 13px);
    font-family: var(--font-mono);
    font-weight: 500;
    border: 1px solid var(--border);
    border-radius: 8px;
    background: var(--surface);
    color: var(--fg-secondary);
    cursor: pointer;
    transition: all 0.15s ease;
    white-space: nowrap;
    display: flex;
    align-items: center;
    gap: 0.25vw;
  }

  .date-chip:hover { border-color: var(--blue-border); color: var(--blue); }

  .date-chip.active {
    border-color: var(--blue);
    background: var(--blue-bg);
    color: var(--blue);
    font-weight: 700;
    box-shadow: 0 2px 6px rgba(59,130,246,0.12);
  }

  .date-chip.today .dc-dot {
    width: 0.3vw; height: 0.3vw;
    min-width: 4px; min-height: 4px;
    border-radius: 50%;
    background: var(--blue);
    flex-shrink: 0;
  }

  /* Settings button + dropdown */
  .settings-wrap {
    position: relative;
  }

  .settings-btn {
    width: 2.4vw; height: 2.4vw;
    min-width: 36px; min-height: 36px;
    border-radius: 10px;
    border: 1px solid var(--border);
    background: var(--surface);
    color: var(--fg-secondary);
    font-size: clamp(16px, 1.1vw, 22px);
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all 0.15s ease;
  }

  .settings-btn:hover {
    background: var(--accent-light);
    color: var(--blue);
    border-color: var(--blue-border);
  }

  .settings-btn.active {
    background: var(--blue);
    color: #fff;
    border-color: var(--blue);
    box-shadow: 0 2px 8px rgba(59,130,246,0.3);
  }

  .settings-dropdown {
    position: absolute;
    bottom: calc(100% + 0.8vh);
    right: 0;
    width: 20vw;
    min-width: 280px;
    max-width: 360px;
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: 14px;
    box-shadow: var(--shadow-lg);
    z-index: 100;
    overflow: hidden;
    display: none;
    animation: slideUp 0.2s ease;
  }

  @keyframes slideUp {
    from { opacity: 0; transform: translateY(8px); }
    to { opacity: 1; transform: translateY(0); }
  }

  .settings-dropdown.show { display: block; }

  .settings-header {
    padding: 1.2vh 1.2vw;
    border-bottom: 1px solid var(--border);
    font-size: clamp(13px, 0.82vw, 16px);
    font-weight: 700;
    color: var(--fg);
    display: flex;
    align-items: center;
    gap: 0.4vw;
  }

  .settings-header .sh-icon { font-size: clamp(16px, 1vw, 20px); }

  .settings-section {
    padding: 1vh 1.2vw;
    border-bottom: 1px solid var(--border-light);
  }

  .settings-section:last-child { border-bottom: none; }

  .settings-section-title {
    font-size: clamp(10px, 0.6vw, 12px);
    font-weight: 700;
    color: var(--muted);
    text-transform: uppercase;
    letter-spacing: 0.06em;
    margin-bottom: 0.6vh;
  }

  .setting-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 0.5vh 0;
    gap: 1vw;
  }

  .setting-info {
    display: flex;
    align-items: center;
    gap: 0.4vw;
  }

  .setting-info .si-icon {
    font-size: clamp(14px, 0.9vw, 18px);
    opacity: 0.6;
  }

  .setting-info .si-text {
    font-size: clamp(12px, 0.72vw, 14px);
    color: var(--fg);
    font-weight: 500;
  }

  .setting-info .si-desc {
    font-size: clamp(10px, 0.55vw, 11px);
    color: var(--muted);
    margin-top: 0.1vh;
  }

  /* Toggle switch */
  .toggle-switch {
    position: relative;
    width: 2.2vw;
    height: 1.2vw;
    min-width: 36px;
    min-height: 20px;
    background: var(--border);
    border-radius: 100px;
    cursor: pointer;
    transition: background 0.2s ease;
    flex-shrink: 0;
  }

  .toggle-switch.on { background: var(--green); }

  .toggle-switch .toggle-knob {
    position: absolute;
    top: 2px;
    left: 2px;
    width: calc(1.2vw - 4px);
    height: calc(1.2vw - 4px);
    min-width: 16px;
    min-height: 16px;
    background: #fff;
    border-radius: 50%;
    box-shadow: 0 1px 3px rgba(0,0,0,0.15);
    transition: left 0.2s ease;
  }

  .toggle-switch.on .toggle-knob {
    left: calc(2.2vw - 1.2vw + 2px);
  }

  /* Select dropdown */
  .setting-select {
    padding: 0.3vh 0.6vw;
    font-size: clamp(11px, 0.65vw, 13px);
    font-family: var(--font-body);
    font-weight: 500;
    border: 1px solid var(--border);
    border-radius: 6px;
    background: var(--bg);
    color: var(--fg);
    cursor: pointer;
    outline: none;
    min-width: 4vw;
  }

  .setting-select:focus {
    border-color: var(--blue);
    box-shadow: 0 0 0 2px var(--accent-glow);
  }

  /* Input field */
  .setting-input {
    padding: 0.3vh 0.6vw;
    font-size: clamp(11px, 0.65vw, 13px);
    font-family: var(--font-body);
    font-weight: 500;
    border: 1px solid var(--border);
    border-radius: 6px;
    background: var(--bg);
    color: var(--fg);
    outline: none;
    width: 6vw;
    min-width: 80px;
  }

  .setting-input:focus {
    border-color: var(--blue);
    box-shadow: 0 0 0 2px var(--accent-glow);
  }

  .setting-input::placeholder {
    color: var(--muted);
  }

  /* Password group */
  .password-group {
    display: flex;
    gap: 0.3vw;
    align-items: center;
  }

  .password-group .setting-input {
    width: 5vw;
    min-width: 70px;
  }

  .pwd-save-btn {
    padding: 0.3vh 0.6vw;
    font-size: clamp(10px, 0.6vw, 12px);
    font-family: var(--font-body);
    font-weight: 600;
    border: 1px solid var(--green-border);
    border-radius: 6px;
    background: var(--green-bg);
    color: #065f46;
    cursor: pointer;
    white-space: nowrap;
    transition: all 0.15s ease;
  }

  .pwd-save-btn:hover {
    background: var(--green);
    color: #fff;
  }

  /* Sidebar open/close transition helper */
  .main-layout.sidebar-closed .qr-sidebar {
    width: 0;
    min-width: 0;
    max-width: 0;
    opacity: 0;
    pointer-events: none;
  }
</style>
</head>
<body>

<!-- ─── HEADER ─── -->
<div class="header">
  <div class="header-left">
    <div class="logo">
      <div class="logo-icon">📅</div>
      活动室<span class="logo-accent">预约看板</span>
    </div>
    <div class="status-cluster">
      <div class="status-dot"></div>
      <span class="status-text" id="statusText">实时同步中</span>
      <svg class="refresh-ring" viewBox="0 0 24 24">
        <circle class="ring-bg" cx="12" cy="12" r="10"/>
        <circle class="ring-fg" cx="12" cy="12" r="10"
                stroke-dasharray="62.83"
                stroke-dashoffset="62.83"
                id="ringCircle"/>
      </svg>
    </div>
  </div>
  <div class="header-right">
    <div class="time-block">
      <span class="tb-icon">🔄</span>
      <div class="tb-content">
        <div class="label">数据更新</div>
        <div class="value dim" id="lastUpdate">--:--</div>
      </div>
    </div>
    <div class="time-block">
      <span class="tb-icon">🕐</span>
      <div class="tb-content">
        <div class="label">当前时间</div>
        <div class="value" id="currentTime">--:--</div>
      </div>
    </div>
  </div>
</div>

<!-- ─── MAIN LAYOUT ─── -->
<div class="main-layout" id="mainLayout">
  <div class="timeline-container" id="timelineContainer"></div>

  <div class="qr-sidebar" id="qrSidebar">
    <div class="qr-card">
      <div class="qr-header">
        <span class="qr-icon">📱</span>
        <div class="qr-title">扫码预约</div>
        <div class="qr-subtitle">微信扫码即可<br>快速预约活动室</div>
      </div>
      <div class="qr-code">
        <div class="qr-pattern" id="qrPattern"></div>
      </div>
      <button class="qr-cta">
        <span>➕</span> 立即预约
      </button>
      <div class="qr-hint">支持提前 7 天预约 · 每人每天限 2 时段</div>
    </div>

    <div class="quick-info">
      <div class="qi-title"><span class="qi-icon">📌</span> 今日概况</div>
      <div class="qi-list" id="qiList">
        <div class="qi-item"><span class="qi-emoji">🏓</span><span class="qi-text">乒乓球</span><span class="qi-val" id="qiPP">-</span></div>
        <div class="qi-item"><span class="qi-emoji">🎱</span><span class="qi-text">台球</span><span class="qi-val" id="qiBQ">-</span></div>
        <div class="qi-item"><span class="qi-emoji">⏰</span><span class="qi-text">营业</span><span class="qi-val">12-23时</span></div>
      </div>
    </div>
  </div>
</div>

<!-- Sidebar toggle -->
<div class="sidebar-toggle" id="sidebarToggle" title="显示/隐藏侧栏">
  <span class="toggle-arrow">▶</span>
</div>

<!-- ─── FOOTER ─── -->
<div class="footer">
  <div class="stats-row" id="statsRow"></div>
  <div class="legend-row">
    <div class="legend-item"><div class="legend-swatch sw-booked"></div> 已预约</div>
    <div class="legend-item"><div class="legend-swatch sw-free"></div> 空闲</div>
    <div class="legend-item"><div class="legend-swatch sw-now"></div> 当前时刻</div>
  </div>
</div>

<!-- ─── BOTTOM TOOLBAR ─── -->
<div class="toolbar">
  <div class="toolbar-group">
    <span class="toolbar-label"><span class="tl-icon">🏠</span> 活动室</span>
    <div class="pill-group" id="areaPills">
      <button class="pill-btn active" data-area="all"><span class="btn-icon">📋</span> 全部</button>
      <button class="pill-btn" data-area="pp"><span class="btn-icon">🏓</span> 乒乓球</button>
      <button class="pill-btn" data-area="bq"><span class="btn-icon">🎱</span> 台球</button>
    </div>
  </div>
  <div class="toolbar-divider"></div>
  <div class="toolbar-group">
    <span class="toolbar-label"><span class="tl-icon">📆</span> 日期</span>
    <div class="date-strip" id="dateStrip"></div>
  </div>
  <div style="flex:1"></div>
  <div class="toolbar-group">
    <div class="settings-wrap">
      <button class="settings-btn" id="settingsBtn" title="设置">
        ⚙️
      </button>
      <div class="settings-dropdown" id="settingsDropdown">
        <div class="settings-header">
          <span class="sh-icon">⚙️</span> 系统设置
        </div>

        <div class="settings-section">
          <div class="settings-section-title">数据刷新</div>
          <div class="setting-row">
            <div class="setting-info">
              <span class="si-icon">⏱️</span>
              <div>
                <div class="si-text">刷新间隔</div>
                <div class="si-desc">自动拉取最新预约数据</div>
              </div>
            </div>
            <select class="setting-select" id="intervalSelect">
              <option value="60">1 分钟</option>
              <option value="300" selected>5 分钟</option>
              <option value="600">10 分钟</option>
              <option value="1800">30 分钟</option>
              <option value="3600">1 小时</option>
            </select>
          </div>
        </div>

        <div class="settings-section">
          <div class="settings-section-title">系统</div>
          <div class="setting-row">
            <div class="setting-info">
              <span class="si-icon">🚀</span>
              <div>
                <div class="si-text">开机自启</div>
                <div class="si-desc">系统启动时自动运行看板</div>
              </div>
            </div>
            <div class="toggle-switch" id="autoStartToggle">
              <div class="toggle-knob"></div>
            </div>
          </div>
        </div>

        <div class="settings-section">
          <div class="settings-section-title">账号</div>
          <div class="setting-row">
            <div class="setting-info">
              <span class="si-icon">👤</span>
              <div>
                <div class="si-text">管理员账号</div>
              </div>
            </div>
            <input class="setting-input" type="text" placeholder="输入账号" id="adminUser" value="admin">
          </div>
          <div class="setting-row">
            <div class="setting-info">
              <span class="si-icon">🔒</span>
              <div>
                <div class="si-text">登录密码</div>
              </div>
            </div>
            <div class="password-group">
              <input class="setting-input" type="password" placeholder="输入密码" id="adminPass" value="••••••">
              <button class="pwd-save-btn" id="pwdSaveBtn">保存</button>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</div>

<script>
const API_DATA = {
  result: {
    area: [
      { key: 64822, val: "乒乓球" },
      { key: 64821, val: "台球" }
    ],
    place: [
      { sid: 38110, pid: 489806, aid: 64822, title: "1号", content: "1号乒乓桌",
        list: [
          { label: "13:08-13:45", start: 1779253680, end: 1779255900, fname: "空闲", status: 0 },
          { label: "13:45-14:45", start: 1779255900, end: 1779259500, fname: "空闲", status: 0 },
          { label: "14:45-15:45", start: 1779259500, end: 1779263100, fname: "空闲", status: 0 },
          { label: "15:45-16:45", start: 1779263100, end: 1779266700, fname: "空闲", status: 0 },
          { label: "16:45-17:45", start: 1779266700, end: 1779270300, fname: "已售", status: 1, order: { id: 1001, user_name: "张轩", phone: "18800268552", date_time: "2026-05-20 16:45~18:45" }},
          { label: "17:45-18:45", start: 1779270300, end: 1779273900, fname: "已售", status: 1, order: { id: 1001, user_name: "张轩", phone: "18800268552", date_time: "2026-05-20 16:45~18:45" }},
          { label: "18:45-19:45", start: 1779273900, end: 1779277500, fname: "空闲", status: 0 },
          { label: "19:45-20:45", start: 1779277500, end: 1779281100, fname: "空闲", status: 0 },
          { label: "20:45-21:45", start: 1779281100, end: 1779284700, fname: "空闲", status: 0 },
          { label: "21:45-22:45", start: 1779284700, end: 1779288300, fname: "空闲", status: 0 },
          { label: "22:45-23:45", start: 1779288300, end: 1779291900, fname: "空闲", status: 0 }
        ]},
      { sid: 38110, pid: 489807, aid: 64822, title: "2号", content: "2号乒乓桌",
        list: [
          { label: "13:08-13:45", start: 1779253680, end: 1779255900, fname: "空闲", status: 0 },
          { label: "13:45-14:45", start: 1779255900, end: 1779259500, fname: "空闲", status: 0 },
          { label: "14:45-15:45", start: 1779259500, end: 1779263100, fname: "空闲", status: 0 },
          { label: "15:45-16:45", start: 1779263100, end: 1779266700, fname: "空闲", status: 0 },
          { label: "16:45-17:45", start: 1779266700, end: 1779270300, fname: "已售", status: 1, order: { id: 1002, user_name: "张轩", phone: "18800268552", date_time: "2026-05-20 16:45~18:45" }},
          { label: "17:45-18:45", start: 1779270300, end: 1779273900, fname: "已售", status: 1, order: { id: 1002, user_name: "张轩", phone: "18800268552", date_time: "2026-05-20 16:45~18:45" }},
          { label: "18:45-19:45", start: 1779273900, end: 1779277500, fname: "空闲", status: 0 },
          { label: "19:45-20:45", start: 1779277500, end: 1779281100, fname: "空闲", status: 0 },
          { label: "20:45-21:45", start: 1779281100, end: 1779284700, fname: "空闲", status: 0 },
          { label: "21:45-22:45", start: 1779284700, end: 1779288300, fname: "空闲", status: 0 },
          { label: "22:45-23:45", start: 1779288300, end: 1779291900, fname: "空闲", status: 0 }
        ]},
      { sid: 38110, pid: 489808, aid: 64822, title: "3号", content: "3号乒乓桌",
        list: [
          { label: "13:08-13:45", start: 1779253680, end: 1779255900, fname: "空闲", status: 0 },
          { label: "13:45-14:45", start: 1779255900, end: 1779259500, fname: "空闲", status: 0 },
          { label: "14:45-15:45", start: 1779259500, end: 1779263100, fname: "空闲", status: 0 },
          { label: "15:45-16:45", start: 1779263100, end: 1779266700, fname: "空闲", status: 0 },
          { label: "16:45-17:45", start: 1779266700, end: 1779270300, fname: "已售", status: 1, order: { id: 1003, user_name: "张轩", phone: "18800268552", date_time: "2026-05-20 16:45~18:45" }},
          { label: "17:45-18:45", start: 1779270300, end: 1779273900, fname: "已售", status: 1, order: { id: 1003, user_name: "张轩", phone: "18800268552", date_time: "2026-05-20 16:45~18:45" }},
          { label: "18:45-19:45", start: 1779273900, end: 1779277500, fname: "空闲", status: 0 },
          { label: "19:45-20:45", start: 1779277500, end: 1779281100, fname: "空闲", status: 0 },
          { label: "20:45-21:45", start: 1779281100, end: 1779284700, fname: "空闲", status: 0 },
          { label: "21:45-22:45", start: 1779284700, end: 1779288300, fname: "空闲", status: 0 },
          { label: "22:45-23:45", start: 1779288300, end: 1779291900, fname: "空闲", status: 0 }
        ]},
      { sid: 38110, pid: 489809, aid: 64821, title: "1号", content: "1号台球桌",
        list: [
          { label: "13:08-13:45", start: 1779253680, end: 1779255900, fname: "空闲", status: 0 },
          { label: "13:45-14:45", start: 1779255900, end: 1779259500, fname: "已售", status: 1, order: { id: 2001, user_name: "李明", phone: "13912345678", date_time: "2026-05-20 13:45~15:45" }},
          { label: "14:45-15:45", start: 1779259500, end: 1779263100, fname: "已售", status: 1, order: { id: 2001, user_name: "李明", phone: "13912345678", date_time: "2026-05-20 13:45~15:45" }},
          { label: "15:45-16:45", start: 1779263100, end: 1779266700, fname: "空闲", status: 0 },
          { label: "16:45-17:45", start: 1779266700, end: 1779270300, fname: "空闲", status: 0 },
          { label: "17:45-18:45", start: 1779270300, end: 1779273900, fname: "已售", status: 1, order: { id: 2002, user_name: "王芳", phone: "15887654321", date_time: "2026-05-20 17:45~19:45" }},
          { label: "18:45-19:45", start: 1779273900, end: 1779277500, fname: "已售", status: 1, order: { id: 2002, user_name: "王芳", phone: "15887654321", date_time: "2026-05-20 17:45~19:45" }},
          { label: "19:45-20:45", start: 1779277500, end: 1779281100, fname: "空闲", status: 0 },
          { label: "20:45-21:45", start: 1779281100, end: 1779284700, fname: "空闲", status: 0 },
          { label: "21:45-22:45", start: 1779284700, end: 1779288300, fname: "空闲", status: 0 },
          { label: "22:45-23:45", start: 1779288300, end: 1779291900, fname: "空闲", status: 0 }
        ]},
      { sid: 38110, pid: 489810, aid: 64821, title: "2号", content: "2号台球桌",
        list: [
          { label: "13:08-13:45", start: 1779253680, end: 1779255900, fname: "空闲", status: 0 },
          { label: "13:45-14:45", start: 1779255900, end: 1779259500, fname: "空闲", status: 0 },
          { label: "14:45-15:45", start: 1779259500, end: 1779263100, fname: "已售", status: 1, order: { id: 2003, user_name: "陈伟", phone: "13666777888", date_time: "2026-05-20 14:45~16:45" }},
          { label: "15:45-16:45", start: 1779263100, end: 1779266700, fname: "已售", status: 1, order: { id: 2003, user_name: "陈伟", phone: "13666777888", date_time: "2026-05-20 14:45~16:45" }},
          { label: "16:45-17:45", start: 1779266700, end: 1779270300, fname: "空闲", status: 0 },
          { label: "17:45-18:45", start: 1779270300, end: 1779273900, fname: "空闲", status: 0 },
          { label: "18:45-19:45", start: 1779273900, end: 1779277500, fname: "已售", status: 1, order: { id: 2004, user_name: "赵丽", phone: "18999888777", date_time: "2026-05-20 18:45~20:45" }},
          { label: "19:45-20:45", start: 1779277500, end: 1779281100, fname: "已售", status: 1, order: { id: 2004, user_name: "赵丽", phone: "18999888777", date_time: "2026-05-20 18:45~20:45" }},
          { label: "20:45-21:45", start: 1779281100, end: 1779284700, fname: "空闲", status: 0 },
          { label: "21:45-22:45", start: 1779284700, end: 1779288300, fname: "空闲", status: 0 },
          { label: "22:45-23:45", start: 1779288300, end: 1779291900, fname: "空闲", status: 0 }
        ]}
    ]
  }
};

const state = {
  area: 'all',
  interval: 300,
  selectedDate: 0,
  lastUpdate: new Date(),
  timer: null,
  sidebarOpen: true,
  autoStart: false
};

const RANGE_START = 12 * 3600;
const RANGE_END = 24 * 3600; // 24:00 — gives 23:45 tick breathing room

function fmt(d) { return d.toLocaleTimeString('zh-CN', { hour12: false, hour: '2-digit', minute: '2-digit' }); }

function maskPhone(phone) {
  if (!phone || phone.length < 7) return phone;
  return phone.slice(0, 3) + '****' + phone.slice(-4);
}

function tsToPct(ts) {
  const d = new Date(ts * 1000);
  const secs = d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds();
  return ((secs - RANGE_START) / (RANGE_END - RANGE_START)) * 100;
}

function getWeekDates() {
  const out = [];
  for (let i = 0; i < 7; i++) { const d = new Date(); d.setDate(d.getDate() + i); out.push(d); }
  return out;
}

function formatDateChip(d) {
  const m = d.getMonth() + 1, day = d.getDate();
  const wd = ['日','一','二','三','四','五','六'][d.getDay()];
  return m + '/' + day + ' 周' + wd;
}

function mergeSlots(slots) {
  const blocks = [];
  let i = 0;
  while (i < slots.length) {
    const s = slots[i];
    if (s.status === 1 && s.order) {
      const orderId = s.order.id || (s.order.user_name + s.order.phone);
      let j = i;
      while (j < slots.length && slots[j].status === 1 && slots[j].order &&
        (slots[j].order.id === orderId || (slots[j].order.user_name === s.order.user_name && slots[j].order.phone === s.order.phone))) j++;
      // Extract time range from date_time
      const timeRange = s.order.date_time.split(' ')[1] || s.label;
      blocks.push({
        type: 'booked',
        startPct: tsToPct(s.start),
        endPct: tsToPct(slots[j - 1].end),
        order: s.order,
        timeRange: timeRange
      });
      i = j;
    } else {
      blocks.push({
        type: 'free',
        startPct: tsToPct(s.start),
        endPct: tsToPct(s.end)
      });
      i++;
    }
  }
  return blocks;
}

function generateQR() {
  const container = document.getElementById('qrPattern');
  const pattern = [
    1,1,1,1,1,1,1,0,1,0,1,
    1,0,0,0,0,0,1,0,0,1,0,
    1,0,1,1,1,0,1,0,1,0,1,
    1,0,1,1,1,0,1,0,0,1,1,
    1,0,1,1,1,0,1,0,1,1,0,
    1,0,0,0,0,0,1,0,0,0,1,
    1,1,1,1,1,1,1,0,1,0,1,
    0,0,0,0,0,0,0,0,0,1,0,
    1,0,1,0,1,1,1,0,1,0,1,
    0,1,0,1,0,0,0,0,1,1,0,
    1,0,1,1,1,0,1,0,1,0,1
  ];
  container.innerHTML = pattern.map(v =>
    '<div class="qr-cell ' + (v ? 'dark' : 'light') + '"></div>'
  ).join('');
}

function render() {
  const container = document.getElementById('timelineContainer');
  const places = API_DATA.result.place;
  const filtered = state.area === 'all' ? places
    : places.filter(p => p.aid === (state.area === 'pp' ? 64822 : 64821));

  const grouped = {};
  filtered.forEach(p => {
    if (!grouped[p.aid]) grouped[p.aid] = [];
    grouped[p.aid].push(p);
  });

  let html = '';
  for (const [aid, group] of Object.entries(grouped)) {
    const areaInfo = API_DATA.result.area.find(a => a.key === Number(aid));
    const areaName = areaInfo ? areaInfo.val : '未知';
    const isPP = Number(aid) === 64822;
    const icon = isPP ? '🏓' : '🎱';
    const iconCls = isPP ? 'pp' : 'bq';
    const dotCls = isPP ? 'pp' : 'bq';

    const now = new Date();
    const nowSecs = now.getHours() * 3600 + now.getMinutes() * 60 + now.getSeconds();
    const nowPct = ((nowSecs - RANGE_START) / (RANGE_END - RANGE_START)) * 100;
    const showNowLine = nowPct >= 0 && nowPct <= 100;
    const pastPct = showNowLine ? nowPct : 0;

    // Ticks: 12:00, 12:45, 13:45, 14:45 ... 23:45
    const tickTimes = [12 * 60]; // 12:00
    for (let m = 12 * 60 + 45; m <= 23 * 60 + 45; m += 60) tickTimes.push(m);
    const ticks = tickTimes.map(m => {
      const secs = m * 60;
      const pct = ((secs - RANGE_START) / (RANGE_END - RANGE_START)) * 100;
      const hh = String(Math.floor(m / 60)).padStart(2, '0');
      const mm = String(m % 60).padStart(2, '0');
      const isCurrent = nowSecs >= secs && nowSecs < secs + 3600;
      return '<div class="time-tick' + (isCurrent ? ' current-hour' : '') + '" data-pct="' + pct + '">' + hh + ':' + mm + '</div>';
    }).join('');

    // Gridlines at every tick position (positioned via JS after render)
    const gridlines = tickTimes.map(m => {
      const secs = m * 60;
      const pct = ((secs - RANGE_START) / (RANGE_END - RANGE_START)) * 100;
      return '<div class="gridline" data-pct="' + pct + '"></div>';
    }).join('');

    let venueRows = '';
    group.forEach(p => {
      const blocks = mergeSlots(p.list);
      let blockHtml = '';

      blocks.forEach(b => {
        const w = b.endPct - b.startPct;
        if (b.type === 'booked') {
          const o = b.order;
          const initial = o.user_name.charAt(0);
          const masked = maskPhone(o.phone);
          blockHtml += '<div class="booking-block booked" style="left:' + b.startPct + '%;width:' + w + '%">'
            + '<div class="booking-content">'
            + '<div class="booking-avatar">' + initial + '</div>'
            + '<div class="booking-details">'
            + '<div class="booking-top-row">'
            + '<span class="booking-name">' + o.user_name + '</span>'
            + '<span class="booking-time-range">' + b.timeRange + '</span>'
            + '<span class="booking-legend-dot"></span>'
            + '</div>'
            + '<div class="booking-bottom-row">'
            + '<span class="booking-phone">📞 ' + masked + '</span>'
            + '</div>'
            + '</div>'
            + '</div></div>';
        } else {
          // Free slot: line-based marker instead of box
          blockHtml += '<div class="free-marker" style="left:' + b.startPct + '%;width:' + w + '%">'
            + '<div class="free-line"></div>'
            + '<div class="free-dot"></div>'
            + '</div>';
        }
      });

      venueRows += '<div class="venue-track">'
        + '<div class="venue-label"><span class="venue-dot ' + dotCls + '"></span><span class="venue-name">' + p.title + '</span></div>'
        + '<div class="venue-timeline">' + blockHtml + '</div>'
        + '</div>';
    });

    // Now-line position: compute as fraction of ruler-track width (same as booking blocks)
    const nowLineHtml = showNowLine
      ? '<div class="now-line" data-pct="' + nowPct + '"><div class="now-label">' + fmt(now) + '</div></div>'
      : '';

    html += '<div class="area-group">'
      + '<div class="area-title-bar">'
      + '<div class="area-icon ' + iconCls + '">' + icon + '</div>'
      + '<span class="area-name">' + areaName + '</span>'
      + '<span class="area-meta">' + group.length + ' 张桌台</span>'
      + '</div>'
      + '<div class="timeline-chart">'
      + '<div class="track-wrapper">'
      + '<div class="time-ruler">'
      + '<div class="label-col">📍 场地</div>'
      + '<div class="ruler-track">' + ticks + '</div>'
      + '</div>'
      + '<div class="track-venue-area">'
      + venueRows
      + '</div>'
      + '<div class="past-overlay" data-pct="' + pastPct + '"></div>'
      + gridlines
      + nowLineHtml
      + '</div>'
      + '</div></div>';
  }

  container.innerHTML = html;

  // Position ticks inside .ruler-track (percentage-based, same coord system as booking blocks)
  container.querySelectorAll('.ruler-track').forEach(track => {
    track.querySelectorAll('.time-tick').forEach(tick => {
      const pct = parseFloat(tick.dataset.pct);
      tick.style.left = pct + '%';
    });
  });

  // Position gridlines, now-line, past-overlay in .track-wrapper (pixel-based via ruler-track width)
  container.querySelectorAll('.timeline-chart').forEach(chart => {
    const labelCol = chart.querySelector('.label-col');
    const ruler = chart.querySelector('.ruler-track');
    if (!ruler) return;
    const labelW = labelCol ? labelCol.offsetWidth : 0;
    const rulerW = ruler.offsetWidth;

    // Now-line
    chart.querySelectorAll('.now-line').forEach(nl => {
      const pct = parseFloat(nl.dataset.pct);
      nl.style.left = (labelW + (pct / 100) * rulerW) + 'px';
    });

    // Gridlines
    chart.querySelectorAll('.gridline').forEach(gl => {
      const pct = parseFloat(gl.dataset.pct);
      gl.style.left = (labelW + (pct / 100) * rulerW) + 'px';
    });

    // Past overlay
    chart.querySelectorAll('.past-overlay').forEach(ov => {
      const pct = parseFloat(ov.dataset.pct);
      ov.style.left = labelW + 'px';
      ov.style.width = ((pct / 100) * rulerW) + 'px';
    });
  });

  renderStats(filtered);
  renderQuickInfo();
}

function renderStats(places) {
  let total = 0, booked = 0, free = 0;
  places.forEach(p => p.list.forEach(s => { total++; if (s.status === 1) booked++; else free++; }));
  document.getElementById('statsRow').innerHTML =
    '<div class="stat-item"><div class="stat-icon-box sib-blue">🏢</div><div class="stat-content"><div class="stat-num c-blue">' + places.length + '</div><div class="stat-label">桌台总数</div></div></div>'
    + '<div class="stat-item"><div class="stat-icon-box sib-green">✅</div><div class="stat-content"><div class="stat-num c-green">' + free + '</div><div class="stat-label">空闲时段</div></div></div>'
    + '<div class="stat-item"><div class="stat-icon-box sib-amber">📋</div><div class="stat-content"><div class="stat-num c-amber">' + booked + '</div><div class="stat-label">已预约</div></div></div>'
    + '<div class="stat-item"><div class="stat-icon-box sib-purple">📊</div><div class="stat-content"><div class="stat-num c-purple">' + total + '</div><div class="stat-label">总时段</div></div></div>';
}

function renderQuickInfo() {
  const places = API_DATA.result.place;
  const ppPlaces = places.filter(p => p.aid === 64822);
  const bqPlaces = places.filter(p => p.aid === 64821);

  let ppBooked = 0, ppFree = 0;
  ppPlaces.forEach(p => p.list.forEach(s => { if (s.status === 1) ppBooked++; else ppFree++; }));
  let bqBooked = 0, bqFree = 0;
  bqPlaces.forEach(p => p.list.forEach(s => { if (s.status === 1) bqBooked++; else bqFree++; }));

  document.getElementById('qiPP').textContent = ppBooked + '预约 / ' + ppFree + '空闲';
  document.getElementById('qiBQ').textContent = bqBooked + '预约 / ' + bqFree + '空闲';
}

function renderDates() {
  const strip = document.getElementById('dateStrip');
  const dates = getWeekDates();
  strip.innerHTML = dates.map((d, i) => {
    const cls = 'date-chip' + (i === state.selectedDate ? ' active' : '');
    const todayDot = i === 0 ? '<span class="dc-dot"></span>' : '';
    return '<button class="' + cls + '" data-i="' + i + '">' + todayDot + formatDateChip(d) + '</button>';
  }).join('');
  strip.querySelectorAll('.date-chip').forEach(btn => {
    btn.addEventListener('click', () => {
      state.selectedDate = parseInt(btn.dataset.i);
      renderDates();
    });
  });
}

function updateClock() {
  document.getElementById('currentTime').textContent = fmt(new Date());
}

function startRing() {
  const circle = document.getElementById('ringCircle');
  const C = 2 * Math.PI * 10;
  circle.style.strokeDasharray = C;
  let elapsed = 0;
  if (state.timer) clearInterval(state.timer);
  state.timer = setInterval(() => {
    elapsed++;
    circle.style.strokeDashoffset = C * (1 - Math.min(elapsed / state.interval, 1));
    if (elapsed >= state.interval) { elapsed = 0; doRefresh(); }
  }, 1000);
}

function doRefresh() {
  state.lastUpdate = new Date();
  document.getElementById('lastUpdate').textContent = fmt(state.lastUpdate);
  render();
}

// Area pills
document.getElementById('areaPills').addEventListener('click', e => {
  const btn = e.target.closest('.pill-btn');
  if (!btn) return;
  document.querySelectorAll('#areaPills .pill-btn').forEach(b => b.classList.remove('active'));
  btn.classList.add('active');
  state.area = btn.dataset.area;
  render();
});

// Sidebar toggle
document.getElementById('sidebarToggle').addEventListener('click', () => {
  state.sidebarOpen = !state.sidebarOpen;
  const layout = document.getElementById('mainLayout');
  const toggle = document.getElementById('sidebarToggle');
  if (state.sidebarOpen) {
    layout.classList.remove('sidebar-closed');
    toggle.classList.remove('collapsed');
  } else {
    layout.classList.add('sidebar-closed');
    toggle.classList.add('collapsed');
  }
});

// Settings dropdown
document.getElementById('settingsBtn').addEventListener('click', (e) => {
  e.stopPropagation();
  const dropdown = document.getElementById('settingsDropdown');
  const btn = document.getElementById('settingsBtn');
  const isOpen = dropdown.classList.contains('show');
  if (isOpen) {
    dropdown.classList.remove('show');
    btn.classList.remove('active');
  } else {
    dropdown.classList.add('show');
    btn.classList.add('active');
  }
});

document.addEventListener('click', (e) => {
  const dropdown = document.getElementById('settingsDropdown');
  const btn = document.getElementById('settingsBtn');
  if (!dropdown.contains(e.target) && !btn.contains(e.target)) {
    dropdown.classList.remove('show');
    btn.classList.remove('active');
  }
});

document.getElementById('settingsDropdown').addEventListener('click', (e) => {
  e.stopPropagation();
});

// Interval select in settings
document.getElementById('intervalSelect').addEventListener('change', (e) => {
  state.interval = parseInt(e.target.value);
  startRing();
});

// Auto-start toggle
document.getElementById('autoStartToggle').addEventListener('click', (e) => {
  state.autoStart = !state.autoStart;
  const toggle = document.getElementById('autoStartToggle');
  if (state.autoStart) {
    toggle.classList.add('on');
  } else {
    toggle.classList.remove('on');
  }
});

// Password save
document.getElementById('pwdSaveBtn').addEventListener('click', () => {
  const btn = document.getElementById('pwdSaveBtn');
  btn.textContent = '已保存 ✓';
  btn.style.background = 'var(--green)';
  btn.style.color = '#fff';
  setTimeout(() => {
    btn.textContent = '保存';
    btn.style.background = '';
    btn.style.color = '';
  }, 1500);
});

generateQR();
renderDates();
doRefresh();
startRing();
setInterval(updateClock, 1000);
setInterval(render, 60000);
</script>
</body>
</html>
