# Start a Debian 12 VM in portable QEMU (headless). No administrator rights required.
#   powershell -ExecutionPolicy Bypass -File start-vm.ps1 main     # main VM (Labs 1-4, Ansible control node)
#   powershell -ExecutionPolicy Bypass -File start-vm.ps1 web1     # Lab 4 target server (start AFTER main)
# Connect:   ssh -i keys\id_ed25519 -p 2222 vitalii@127.0.0.1      (main)
#            ssh -i keys\id_ed25519 -p 8185 deployer@127.0.0.1     (web1)
# Shut down: ssh ... "sudo poweroff"
# If WHPX acceleration is unavailable:  start-vm.ps1 main tcg
param([string]$Name = "main", [string]$Accel = "whpx")

$vm   = Split-Path -Parent $MyInvocation.MyCommand.Path
$qemu = Join-Path (Split-Path -Parent (Split-Path -Parent $vm)) "tools\qemu\qemu\qemu-system-x86_64.exe"

if ($Accel -eq "whpx") { $acc = "whpx,kernel-irqchip=off"; $cpu = "Westmere" } else { $acc = "tcg,thread=multi"; $cpu = "max" }

if ($Name -eq "main") {
    $mem = "6144"; $smp = "4"
    $fwd  = "hostfwd=tcp:127.0.0.1:2222-:22,hostfwd=tcp:127.0.0.1:8180-:80,hostfwd=tcp:127.0.0.1:8181-:8080,hostfwd=tcp:127.0.0.1:8182-:8081,hostfwd=tcp:127.0.0.1:8183-:8082"
    $mac1 = "52:54:00:12:34:10"; $mac2 = "52:54:00:56:00:10"
    $lan  = "socket,id=lan,listen=127.0.0.1:8188"
} else {
    $mem = "2048"; $smp = "2"
    $fwd  = "hostfwd=tcp:127.0.0.1:8185-:22,hostfwd=tcp:127.0.0.1:8184-:80"
    $mac1 = "52:54:00:12:34:11"; $mac2 = "52:54:00:56:01:01"
    $lan  = "socket,id=lan,connect=127.0.0.1:8188"
}

# relative paths (working directory = this folder) keep non-ASCII characters out of the QEMU command line
$qargs = @(
    "-name", "devops-$Name",
    "-L", "..\..\tools\qemu\qemu\share",
    "-machine", "q35", "-accel", $acc, "-cpu", $cpu, "-smp", $smp, "-m", $mem,
    "-drive", "file=$Name.qcow2,if=virtio,format=qcow2",
    "-drive", "file=seed-$Name.iso,if=virtio,format=raw,readonly=on",
    "-netdev", "user,id=nat,$fwd", "-device", "virtio-net-pci,netdev=nat,mac=$mac1",
    "-netdev", $lan, "-device", "virtio-net-pci,netdev=lan,mac=$mac2",
    "-display", "none", "-serial", "file:serial-$Name.log",
    "-monitor", "none"
)
$p = Start-Process -FilePath $qemu -ArgumentList $qargs -WorkingDirectory $vm -WindowStyle Hidden -PassThru `
        -RedirectStandardError "$vm\qemu-$Name.err" -RedirectStandardOutput "$vm\qemu-$Name.out"
$p.Id | Out-File -Encoding ascii "$vm\qemu-$Name.pid"
Write-Output "QEMU ($Name, accel=$Accel) PID $($p.Id)"
