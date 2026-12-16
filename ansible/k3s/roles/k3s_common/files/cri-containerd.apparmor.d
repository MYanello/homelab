abi <abi/3.0>,

#include <tunables/global>

profile cri-containerd.apparmor.d flags=(attach_disconnected,mediate_deleted) {
  #include <abstractions/base>

  network,
  capability,
  file,
  umount,
  # Host (privileged) processes may send signals to container processes.
  signal (receive) peer=unconfined,
  # runc may send signals to container processes.
  signal (receive) peer=runc,
  # crun may send signals to container processes.
  signal (receive) peer=crun,
  # Manager may send signals to container processes.
  signal (receive) peer=unconfined,
  # Container processes may send signals amongst themselves.
  signal (send,receive) peer=cri-containerd.apparmor.d,
  # In stacking mode, exec'd processes may have a stacked profile, whose
  # label lists this profile alongside the others it is stacked with.
  # The components are ordered lexically, not by stacking order, so this
  # profile can appear at either end or in the middle; all three positions
  # need a rule. ** rather than *, because * stops at "/", and both profile
  # names and the remaining components can contain one.
  signal (send,receive) peer=cri-containerd.apparmor.d//&**,
  signal (send,receive) peer=**//&cri-containerd.apparmor.d,
  signal (send,receive) peer=**//&cri-containerd.apparmor.d//&**,

  deny @{PROC}/* w,   # deny write for all files directly in /proc (not in a subdir)
  # deny write to files not in /proc/<number>/** or /proc/sys/**
  deny @{PROC}/{[^1-9/],[^1-9/][^0-9/],[^1-9s/][^0-9y/][^0-9s/],[^1-9/][^0-9/][^0-9/][^0-9/]*}/** w,
  deny @{PROC}/sys/[^k]** w,  # deny /proc/sys except /proc/sys/k* (effectively /proc/sys/kernel)
  deny @{PROC}/sys/kernel/{?,??,[^s][^h][^m]**} w,  # deny everything except shm* in /proc/sys/kernel/
  deny @{PROC}/sysrq-trigger rwklx,
  deny @{PROC}/kcore rwklx,

  deny mount,

  deny /sys/[^f]*/** wklx,
  deny /sys/f[^s]*/** wklx,
  deny /sys/fs/[^c]*/** wklx,
  deny /sys/fs/c[^g]*/** wklx,
  deny /sys/fs/cg[^r]*/** wklx,
  deny /sys/firmware/** rwklx,
  deny /sys/devices/virtual/powercap/** rwklx,
  deny /sys/kernel/security/** wklx,

  # allow processes within the container to trace each other,
  # provided all other LSM and yama setting allow it.
  ptrace (trace,tracedby,read,readby) peer=cri-containerd.apparmor.d,
  # Same three stacked-label positions as the signal rules above.
  ptrace (trace,tracedby,read,readby) peer=cri-containerd.apparmor.d//&**,
  ptrace (trace,tracedby,read,readby) peer=**//&cri-containerd.apparmor.d,
  ptrace (trace,tracedby,read,readby) peer=**//&cri-containerd.apparmor.d//&**,
}
