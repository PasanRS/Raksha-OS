#!/usr/bin/env bash
set -euo pipefail

if [[ ${EUID} -ne 0 ]]; then
    echo "Run this installer as root: sudo $0" >&2
    exit 1
fi

source_root=/opt/raksha-os
target_source=${source_root}/systemd/raksha-ash.target
part_of_source=${source_root}/systemd/raksha-ash-part-of.conf
systemd_root=/etc/systemd/system
drop_in_name=50-raksha-ash-target.conf

managed_units=(
    raksha-cognitive.service
    raksha-harness.service
    raksha-dashboard.service
    raksha-gateway.service
    ash-interface.service
    ash-native-executor.service
    ash-task-worker.service
    ash-whatsapp.service
    ash-defibrillator.service
    raksha-defibrillator.service
    ash-core.timer
    ash-heartbeat.timer
    ash-dreaming.timer
    ash-memory.timer
    ash-core.service
    ash-heartbeat.service
    ash-dreaming.service
    ash-memory.service
)

for source_file in "${target_source}" "${part_of_source}"; do
    if [[ ! -f ${source_file} ]]; then
        echo "Missing source file: ${source_file}" >&2
        exit 1
    fi
done

backup_root=
backup_existing() {
    local live_path=$1
    local relative_path

    if [[ ! -e ${live_path} ]] || cmp -s "${live_path}" "$2"; then
        return
    fi

    if [[ -z ${backup_root} ]]; then
        backup_root=/tmp/raksha-ash-target-backup-$(date +%Y%m%d-%H%M%S)
        mkdir -p "${backup_root}"
    fi

    relative_path=${live_path#${systemd_root}/}
    mkdir -p "${backup_root}/$(dirname "${relative_path}")"
    cp -a "${live_path}" "${backup_root}/${relative_path}"
}

live_target=${systemd_root}/raksha-ash.target
backup_existing "${live_target}" "${target_source}"
install -m 0644 "${target_source}" "${live_target}"

for unit in "${managed_units[@]}"; do
    drop_in_dir=${systemd_root}/${unit}.d
    live_drop_in=${drop_in_dir}/${drop_in_name}
    mkdir -p "${drop_in_dir}"
    backup_existing "${live_drop_in}" "${part_of_source}"
    install -m 0644 "${part_of_source}" "${live_drop_in}"
done

systemctl daemon-reload
systemctl enable --now raksha-ash.target

echo "Installed and activated raksha-ash.target without restarting the live stack."
if [[ -n ${backup_root} ]]; then
    echo "Previous files were backed up under ${backup_root}."
fi
