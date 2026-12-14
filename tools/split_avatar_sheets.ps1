param(
    [Parameter(Mandatory = $true)][string]$SourceDirectory,
    [string]$DestinationDirectory = (Join-Path $PSScriptRoot '../assets/images/main_screen/avatars')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
# Deterministic crops retain the uploaded artwork's pixels and native resolution.
# Only pixels outside the circular portrait rim become transparent.
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class AvatarSheetCrop {
    public static void Save(string source, string target, int x, int y, int width, int height) {
        using (var sheet = new Bitmap(source)) {
            if (sheet.Width != 1254 || sheet.Height != 1254)
                throw new ArgumentException("Expected the original 1254 x 1254 avatar sheet.");
            using (var avatar = sheet.Clone(new Rectangle(x, y, width, height), PixelFormat.Format32bppArgb)) {
                double rx = (width - 1) / 2.0, ry = (height - 1) / 2.0;
                for (int py = 0; py < height; py++) {
                    for (int px = 0; px < width; px++) {
                        double dx = (px - rx) / rx, dy = (py - ry) / ry;
                        double coverage = Math.Max(0, Math.Min(1, (1 - Math.Sqrt(dx * dx + dy * dy)) * Math.Min(rx, ry) + .5));
                        if (coverage >= 1) continue;
                        Color original = avatar.GetPixel(px, py);
                        avatar.SetPixel(px, py, Color.FromArgb((int)Math.Round(original.A * coverage), original.R, original.G, original.B));
                    }
                }
                avatar.Save(target, ImageFormat.Png);
            }
        }
    }
}
'@

$portraits = @(
    @{name='Liam'; sheet=1; rect=@(31,28,564,572); description='Boy with green cap'},
    @{name='Mia'; sheet=1; rect=@(644,28,572,575); description='Girl with pink bow'},
    @{name='Noah'; sheet=1; rect=@(31,645,566,578); description='Boy with blue glasses'},
    @{name='Luna'; sheet=1; rect=@(643,645,565,577); description='Girl with yellow butterfly clips'},
    @{name='Leo'; sheet=2; rect=@(38,26,548,559); description='Boy with red headband'},
    @{name='Ava'; sheet=2; rect=@(663,26,550,559); description='Girl with purple star clip'},
    @{name='Ethan'; sheet=2; rect=@(38,654,548,559); description='Boy with orange headphones'},
    @{name='Zoe'; sheet=2; rect=@(661,654,552,560); description='Girl with two curly buns'},
    @{name='Lucas'; sheet=3; rect=@(30,31,564,568); description='Boy with blue scarf'},
    @{name='Chloe'; sheet=3; rect=@(650,33,569,567); description='Girl with orange glasses'},
    @{name='Oliver'; sheet=3; rect=@(28,648,565,573); description='Boy with explorer hat'},
    @{name='Sofia'; sheet=3; rect=@(648,647,566,574); description='Girl with teal bow'}
)

New-Item -ItemType Directory -Path $DestinationDirectory -Force | Out-Null
$catalog = foreach ($portrait in $portraits) {
    $source = Join-Path $SourceDirectory ('avatars_sheet_{0:D2}.png' -f $portrait.sheet)
    $filename = $portrait.name.ToLowerInvariant() + '.png'
    $target = Join-Path $DestinationDirectory $filename
    $rect = $portrait.rect
    [AvatarSheetCrop]::Save($source, $target, $rect[0], $rect[1], $rect[2], $rect[3])
    [ordered]@{name=$portrait.name; file=$filename; description=$portrait.description; sheet=$portrait.sheet; crop=$rect}
}
$catalog | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $DestinationDirectory 'avatars.json') -Encoding UTF8
$catalog | ForEach-Object { '{0}: {1} ({2})' -f $_.name, $_.file, $_.description }
