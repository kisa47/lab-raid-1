destroy_domain() {
    local domain_name=$1
    virsh --connect qemu:///system destroy $domain_name
    virsh --connect qemu:///system undefine $domain_name
}

destroy_domain "lab-raid-1"