#!/bin/bash
set -e

# settings
LAB_NAME="lab-raid-1"
ROOT_PASSWORD="password"
VM_IMAGE_DIR="~/images"
VM_IMAGE_DIR=/home/vsurtsov/labs/disks
BASE_IMAGE_NAME="debian-13-generic-amd64.qcow2"
TMP_DIR=/tmp/$LAB_NAME

RESIZE=+150M

create_thin_clone() {
    local vm_name=$1
    local ip_addr=$2
    local ram_size=$3
    local userdata_file=$TMP_DIR/$vm_name
    local network_config_file=$TMP_DIR/${vm_name}_network

    local disk_path="${VM_IMAGE_DIR}/${vm_name}.qcow2"
    local disk_path_0="${VM_IMAGE_DIR}/${vm_name}_0.qcow2"
    local disk_path_1="${VM_IMAGE_DIR}/${vm_name}_1.qcow2"
    local disk_path_2="${VM_IMAGE_DIR}/${vm_name}_2.qcow2"

    if ! virsh --connect qemu:///system dominfo "${vm_name}" >/dev/null 2>&1; then
        echo "Создаю тонкий клон для ${vm_name}..."
        
        mkdir -p $TMP_DIR
        # Создаем overlay-диск (копия при записи)
        qemu-img create -f qcow2 -b "${VM_IMAGE_DIR}/${BASE_IMAGE_NAME}" -F qcow2 "${disk_path}"

        qemu-img create -f qcow2 ${disk_path_0} 1G
        qemu-img create -f qcow2 ${disk_path_1} 1G
        qemu-img create -f qcow2 ${disk_path_2} 1G

        cat << EOF > $userdata_file
#cloud-config

hostname: $vm_name
ssh_pwauth: true

users:
  - name: student
    groups: users
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
chpasswd:
  list: |
    root:password
    student:password
  expire: False
EOF

cat << EOF > ${network_config_file}
version: 2
ethernets:
  enp1s0:
    dhcp4: false
    dhcp6: false
    addresses:
      - $ip_addr/24
    gateway4: 192.168.122.1
    nameservers:
      addresses:
        - 192.168.122.1
        - 8.8.8.8
EOF

        virt-install --connect qemu:///system \
            --name "${vm_name}" \
            --memory $ram_size --vcpus 1 \
            --os-variant debian13 \
            --network network="default" \
            --disk path="${disk_path}",format=qcow2 \
            --disk path="${disk_path_0}",format=qcow2 \
            --disk path="${disk_path_1}",format=qcow2 \
            --disk path="${disk_path_2}",format=qcow2 \
            --import \
            --cloud-init user-data="${userdata_file}",network-config="${network_config_file}" \
            --autostart \
            --noautoconsole \
            --wait 1 || true
    else
        echo "ВМ ${vm_name} уже существует."
    fi
}

create_thin_clone "lab-raid-1" "192.168.122.201" "2048"
