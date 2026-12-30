<#
Clicks in the finished game as a player does (FR-037 AC-1, RUNBOOK.md): the button of the mouse is held for 130 ms.
  powershell -ExecutionPolicy Bypass -File tools/release/click-exe.ps1 -Exe <Mustangimaa.exe> -Out <folder> [-FullScreen]

It copies the exe into a new folder of its own with a made-up player, starts it like a player, and sends window messages to its window
only, so the user's own mouse stays where it is. It never touches another game or its save folder. It writes a picture before and after
every click and clicks.json into -Out. Look at the pictures: the test tests/acceptance/static/mouse.test.mjs only sees that they differ.

The screen must not be locked: Windows draws no windows then, and the script stops.
The places of the buttons are those of a screen of 1920 x 1080, ages 5-6, small letters. When a menu changes, change them here.
#>
param(
	[Parameter(Mandatory)] [string] $Exe,
	[Parameter(Mandatory)] [string] $Out,
	[switch] $FullScreen
)
$ErrorActionPreference = 'Stop'
$HoldMs = 130

Add-Type -ReferencedAssemblies System.Drawing @'
using System;
using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Threading;

public static class GameWindow {
	[StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
	delegate bool Each(IntPtr window, IntPtr unused);
	[DllImport("user32.dll")] static extern bool EnumWindows(Each each, IntPtr unused);
	[DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
	[DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
	[DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
	[DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect rect);
	[DllImport("user32.dll")] static extern bool GetClientRect(IntPtr window, out Rect rect);
	[DllImport("user32.dll")] static extern bool PostMessage(IntPtr window, uint message, IntPtr a, IntPtr b);
	[DllImport("user32.dll")] static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
	[DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint kind);
	[DllImport("user32.dll")] static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

	/// Real pixels, also when the screens of the PC have different scaling (-4: per monitor, version 2).
	public static void RealPixels() { SetProcessDPIAware(); SetThreadDpiAwarenessContext((IntPtr)(-4)); }
	[DllImport("wtsapi32.dll")] static extern bool WTSQuerySessionInformation(IntPtr server, int session, int what, out IntPtr answer, out int length);
	[DllImport("wtsapi32.dll")] static extern void WTSFreeMemory(IntPtr memory);

	/// Whether somebody is at the PC or it is locked: WTSSessionInfoEx, SessionFlags 1 = not locked.
	public static bool Unlocked() {
		IntPtr answer; int length;
		if (!WTSQuerySessionInformation(IntPtr.Zero, -1, 25, out answer, out length)) return false;
		int flags = Marshal.ReadInt32(answer, 16);      // after Level and its padding, SessionId and SessionState
		WTSFreeMemory(answer);
		return flags == 1;
	}
	/// A window that is not drawn has one colour all over.
	public static bool Flat(Bitmap b) {
		Color first = b.GetPixel(0, 0);
		for (int x = 0; x < b.Width; x += b.Width / 20) for (int y = 0; y < b.Height; y += b.Height / 20) if (b.GetPixel(x, y) != first) return false;
		return true;
	}
	public static IntPtr Find(int process) {
		IntPtr found = IntPtr.Zero;
		EnumWindows((w, u) => { uint p; GetWindowThreadProcessId(w, out p); if (p == process && IsWindowVisible(w)) { found = w; return false; } return true; }, IntPtr.Zero);
		return found;
	}
	public static Size Inside(IntPtr window) { Rect r; GetClientRect(window, out r); return new Size(r.Right, r.Bottom); }
	static IntPtr At(int x, int y) { return (IntPtr)((y << 16) | (x & 0xffff)); }

	/// Presses, holds and lets go; returns how long the button was really held, in milliseconds.
	public static double Click(IntPtr window, int x, int y, int hold) {
		PostMessage(window, 0x0200, IntPtr.Zero, At(x, y));      // WM_MOUSEMOVE
		Thread.Sleep(40);
		PostMessage(window, 0x0201, (IntPtr)1, At(x, y));        // WM_LBUTTONDOWN
		var watch = Stopwatch.StartNew();
		Thread.Sleep(hold);
		PostMessage(window, 0x0202, IntPtr.Zero, At(x, y));      // WM_LBUTTONUP
		return watch.Elapsed.TotalMilliseconds;
	}
	public static void Type(IntPtr window, string text) {
		foreach (char c in text) { Key(window, c); }
	}
	public static void Key(IntPtr window, int key) {
		int lp = 1 | (int)(MapVirtualKey((uint)key, 0) << 16);
		PostMessage(window, 0x0100, (IntPtr)key, (IntPtr)lp);    // WM_KEYDOWN
		Thread.Sleep(60);
		PostMessage(window, 0x0101, (IntPtr)key, (IntPtr)(lp | (3 << 30)));
		Thread.Sleep(60);
	}
	/// A picture of the inside of the game's window. For full screen Windows only has an old one, so then it is taken from the screen,
	/// and only while the game is in front: the user's other windows must never be in a picture.
	public static Bitmap Picture(IntPtr window, bool whole) {
		if (whole && GetForegroundWindow() != window) throw new Exception("Another window came in front of the game. Leave the game in front and start again.");
		Size s = Inside(window);
		var b = new Bitmap(s.Width, s.Height);
		using (Graphics g = Graphics.FromImage(b)) {
			if (whole) {
				Rect r; GetWindowRect(window, out r);
				g.CopyFromScreen(r.Left, r.Top, 0, 0, s);
			} else {
				IntPtr dc = g.GetHdc();
				PrintWindow(window, dc, 3);
				g.ReleaseHdc(dc);
			}
		}
		return b;
	}
}
'@

[GameWindow]::RealPixels()
if (-not [GameWindow]::Unlocked()) { throw 'The screen is locked. Unlock it and start again.' }

$Exe = (Resolve-Path $Exe).Path
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$home_ = Join-Path ([IO.Path]::GetTempPath()) ('mustangimaa-klops-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory (Join-Path $home_ 'save') | Out-Null
Copy-Item $Exe $home_

$bars = '{"clean":60,"energy":80,"food":50,"mood":60,"water":50}'
$player = '{"format":1,"name":"Proov","avatar":{"face":"face1","gender":"girl"},"age_group":"5-6","letter_case":"lower","read_aloud":false,' +
	'"reminder_minutes":0,"location":"stall","horse_location":"stall","selected_horse":"h1","last_played":1,"play_time":1,"pony_finishes":0,' +
	'"meadow_unlocked":false,"awards":[],"best":{},"explained":["care","gate","riding","helmet"],' +
	'"math":{"stage":1,"stage_play_time":0,"stage_solved":0,"solved":0,"mixed":false,"recent":[],"history":[]},' +
	'"horses":[{"id":"h1","type":"pony","name":"T\u00e4pi","coat":"dun","stall":1,"colic_until":0,"treats":[],"bars":' + $bars + '},' +
	'{"id":"h2","type":"horse","name":"Tuisk","coat":"bay","stall":2,"colic_until":0,"treats":[],"bars":' + $bars + '}]}'
$plain = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText((Join-Path $home_ 'save/p0000000000000001.json'), $player, $plain)
if (-not $FullScreen) { [IO.File]::WriteAllText((Join-Path $home_ 'seaded.json'), '{"fullscreen": false, "window_size": "1280x720"}', $plain) }

$game = Start-Process (Join-Path $home_ (Split-Path $Exe -Leaf)) -WorkingDirectory $home_ -PassThru
$clicks = New-Object Collections.ArrayList
$script:number = 0

function Get-Picture([string] $name) {
	$b = [GameWindow]::Picture($script:window, [bool] $FullScreen)
	if ([GameWindow]::Flat($b)) { throw 'Windows does not draw the game: the picture has one colour. Is the screen locked?' }
	if ($name) { $b.Save((Join-Path $Out $name), [Drawing.Imaging.ImageFormat]::Png) }
	return $b
}

# The colour at a place of the screen of 1920 x 1080.
function Get-Colour([int] $x, [int] $y) {
	$b = Get-Picture ''
	$c = $b.GetPixel([int]($x * $b.Width / 1920), [int]($y * $b.Height / 1080))
	$b.Dispose()
	return $c
}

function Send-Click([int] $x, [int] $y) {
	$s = [GameWindow]::Inside($script:window)
	return [GameWindow]::Click($script:window, [int]($x * $s.Width / 1920), [int]($y * $s.Height / 1080), $HoldMs)
}

function Invoke-Click([string] $button, [int] $x, [int] $y, [string] $effect, [int] $wait = 900) {
	$script:number++
	$before = '{0:00}-{1}-enne.png' -f $script:number, $button
	$after = '{0:00}-{1}-parast.png' -f $script:number, $button
	(Get-Picture $before).Dispose()
	$held = Send-Click $x $y
	Start-Sleep -Milliseconds $wait
	(Get-Picture $after).Dispose()
	[void] $clicks.Add([ordered]@{ button = $button; held_ms = [Math]::Round($held, 1); before = $before; after = $after; effect = $effect })
	Write-Host ('{0,-12} held {1:0} ms  {2}' -f $button, $held, $effect)
}

try {
	$script:window = [IntPtr]::Zero
	for ($i = 0; $i -lt 120 -and $script:window -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 500; $script:window = [GameWindow]::Find($game.Id) }
	if ($script:window -eq [IntPtr]::Zero) { throw 'The game shows no window.' }
	Start-Sleep -Seconds 9      # the farm is built, and a window has found its place
	$size = [GameWindow]::Inside($script:window)
	Write-Host "Inside of the window: $($size.Width) x $($size.Height)"

	Invoke-Click 'start' 960 676 'the start screen opens the page Juhtimine'
	Invoke-Click 'controls' 1707 146 'Tagasi on the page Juhtimine leads to the start screen'
	Invoke-Click 'start' 823 532 'the player opens, the farm is shown' 2500
	Invoke-Click 'farm_menu' 142 720 'Vaheta hobust: the name above the bars changes'
	Invoke-Click 'farm_menu' 142 612 'Toit: hay and oats are shown'
	Invoke-Click 'farm_menu' 142 352 'Heinad: the horse eats, the yellow bar grows'
	Invoke-Click 'pause' 426 70 'the pause menu opens'
	Invoke-Click 'pause' 960 524 'Juhtimine opens from the pause'
	Invoke-Click 'controls' 1707 146 'Tagasi leads back to the pause'
	Invoke-Click 'pause' 960 424 'Jatka: the farm goes on'

	# The gate asks 6-9 times 6-9 and a wrong answer leads back to the farm, so one answer is tried until it is right.
	for ($try = 1; $try -le 80; $try++) {
		if ($try -eq 1) { Invoke-Click 'gear' 358 70 'the gate for parents opens' } else { [void](Send-Click 358 70); Start-Sleep -Milliseconds 500 }
		[GameWindow]::Type($script:window, '56')
		[GameWindow]::Key($script:window, 13)
		Start-Sleep -Milliseconds 500
		$c = Get-Colour 1600 127      # "Sulge" of the settings is there and has the main colour
		if ($c.R -lt 40 -and $c.G -gt 90 -and $c.G -lt 150) { break }
		if ($try -eq 80) { throw 'The gate for parents did not open.' }
	}
	Write-Host "The gate opened at try $try."
	Invoke-Click 'settings' 1081 404 'Madal is chosen, the 3D picture is coarser' 1200
	Invoke-Click 'settings' 1612 331 'Graafika tapsemalt opens the graphics page'
	Invoke-Click 'graphics' 484 298 'resolution 100 %: the level becomes Oma' 1200
	# Resolutions above 100 % are offered up to a width of 3840; without them there is one row less above the rest.
	$up = if ($size.Width * 1.25 -gt 3840) { 59 } else { 0 }
	Invoke-Click 'graphics' 148 (460 - $up) 'shadows off' 1200
	Invoke-Click 'graphics' 402 (564 - $up) 'smoothing 4x' 1200
	Invoke-Click 'graphics' 859 (564 - $up) 'thick grass' 1200
	Invoke-Click 'graphics' 811 72 'Tagasi leads to the settings'
	Invoke-Click 'settings' 1692 127 'Sulge leads to the farm'
}
finally {
	if (-not $game.HasExited) { [void] $game.CloseMainWindow(); if (-not $game.WaitForExit(8000)) { $game.Kill(); $game.WaitForExit() } }
	Start-Sleep -Milliseconds 500
	if (Test-Path (Join-Path $home_ 'seaded.json')) { Copy-Item (Join-Path $home_ 'seaded.json') (Join-Path $Out 'seaded-parast.json') }
	Remove-Item -Recurse -Force $home_
}
$result = [ordered]@{
	exe_sha256 = (Get-FileHash $Exe -Algorithm SHA256).Hash.ToLower(); sent_by = 'window messages'
	window = "$($size.Width)x$($size.Height)"; full_screen = [bool] $FullScreen; clicks = $clicks
}
[IO.File]::WriteAllText((Join-Path $Out 'clicks.json'), ($result | ConvertTo-Json -Depth 5), $plain)
Write-Host "$($clicks.Count) clicks -> $Out"
