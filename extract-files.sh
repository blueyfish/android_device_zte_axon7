#!/bin/bash
#
# Copyright (C) 2016 The CyanogenMod Project
# Copyright (C) 2017-2020 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

set -e

DEVICE=axon7
VENDOR=zte

# Load extract_utils and do some sanity checks
MY_DIR="${BASH_SOURCE%/*}"
if [[ ! -d "${MY_DIR}" ]]; then MY_DIR="${PWD}"; fi

ANDROID_ROOT="${MY_DIR}/../../.."

HELPER="${ANDROID_ROOT}/tools/extract-utils/extract_utils.sh"
if [ ! -f "${HELPER}" ]; then
    echo "Unable to find helper script at ${HELPER}"
    exit 1
fi
source "${HELPER}"

# Default to sanitizing the vendor folder before extraction
CLEAN_VENDOR=true

KANG=
SECTION=

while [ "${#}" -gt 0 ]; do
    case "${1}" in
        -n | --no-cleanup )
                CLEAN_VENDOR=false
                ;;
        -k | --kang )
                KANG="--kang"
                ;;
        -s | --section )
                SECTION="${2}"; shift
                CLEAN_VENDOR=false
                ;;
        * )
                SRC="${1}"
                ;;
    esac
    shift
done

if [ -z "${SRC}" ]; then
    SRC=adb
fi

function blob_fixup() {
    case "${1}" in
    # Move telephony packages to /system_ext
    system_ext/etc/init/dpmd.rc)
        sed -i "s/\/system\/product\/bin\//\/system\/system_ext\/bin\//g" "${2}"
        ;;
    # Move telephony packages to /system_ext
    system_ext/etc/permissions/com.qti.dpmframework.xml|system_ext/etc/permissions/dpmapi.xml)
        sed -i "s/\/system\/product\/framework\//\/system\/system_ext\/framework\//g" "${2}"
        ;;
    # Move telephony packages to /system_ext
    system_ext/etc/permissions/qcrilhook.xml)
        sed -i "s/\/product\/framework\//\/system\/system_ext\/framework\//g" "${2}"
        ;;
    # Provide libcutils string functions
    system_ext/lib64/libdpmframework.so)
        grep -q "libcutils_shim.so" "${2}" || "${PATCHELF}" --add-needed "libcutils_shim.so" "${2}"
        ;;
    # Load NXP container profiles from vendor
    vendor/lib/libtfa9890.so)
        sed -i "s|/etc/settings/stereo_qcom_spk.cnt|/vendor/etc/tfa/stereo_qc_spk.cnt|g" "${2}"
        sed -i "s|/etc/settings/mono_qcom_rcv.cnt|/vendor/etc/tfa/mono_qc_rcv.cnt|g" "${2}"
        sed -i "s|/etc/settings/mono_qcom_spk_l.cnt|/vendor/etc/tfa/mono_qc_spk_l.cnt|g" "${2}"
        sed -i "s|/etc/settings/mono_qcom_spk_r.cnt|/vendor/etc/tfa/mono_qc_spk_r.cnt|g" "${2}"
        sed -i "s|/etc/settings/stereo_qcom_spk_l.cnt|/vendor/etc/tfa/stereo_qc_spk_l.cnt|g" "${2}"
        sed -i "s|/etc/settings/stereo_qcom_spk_r.cnt|/vendor/etc/tfa/stereo_qc_spk_r.cnt|g" "${2}"
        ;;
    # Correct android.hidl.manager@1.0-java jar name
    system_ext/etc/permissions/qti_libpermissions.xml)
        sed -i "s|name=\"android.hidl.manager-V1.0-java|name=\"android.hidl.manager@1.0-java|g" "${2}"
        ;;
    # Shim libui GraphicBuffer lock functions
    vendor/lib/libFNVfbEngineHAL.so|vendor/lib/libZEffectLib.so)
        grep -q "libui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libui_shim.so" "${2}"
        ;;
    # Shim libgui GraphicBufferProducer functions
    system_ext/lib64/lib-imscamera.so)
        grep -q "libgui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libgui_shim.so" "${2}"
        ;;
    system_ext/lib64/lib-imsvideocodec.so)
        grep -q "libgui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libgui_shim.so" "${2}"
        grep -q "libui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libui_shim.so" "${2}"
        ;;
    # Patch service.bootanim.exit in camera HAL
    vendor/lib/hw/camera.msm8996.so)
        sed -i "s/service.bootanim.exit/service.bootanim.zzzz/g" "${2}"
        ;;
    # Patch blobs for VNDK
    vendor/lib/libFNVfbEngineHAL.so)
        "${PATCHELF}" --remove-needed "libandroid.so" "${2}"
        ;;
    vendor/bin/gx_fpd)
        "${PATCHELF}" --remove-needed "libunwind.so" "${2}"
        "${PATCHELF}" --remove-needed "libbacktrace.so" "${2}"
        grep -q "libbinder_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbinder_shim.so" "${2}"
        ;;
    vendor/lib64/hw/fingerprint.msm8996.so)
        "${PATCHELF}" --remove-needed "libandroid_runtime.so" "${2}"
        ;;
    # Hex edit libaudcal.so to store acdbdata in new paths
    vendor/lib/libaudcal.so|vendor/lib64/libaudcal.so)
        sed -i "s|/data/vendor/misc/audio/acdbdata/delta/|/data/vendor/audio/acdbdata/delta/\x00\x00\x00\x00\x00|g" "${2}"
        ;;
    # Fix soname for Vulkan libraries
    vendor/lib64/hw/vulkan.msm8996.so)
        "${PATCHELF}" --set-soname "vulkan.msm8996.so" "${2}"
        ;;
    # Fix protobuf missing symbol
    vendor/lib64/libril-qc-hal-qmi.so|vendor/lib64/libsettings.so)
        "${PATCHELF}" --replace-needed "libprotobuf-cpp-full.so" "libprotobuf-cpp-full-v29.so" "${2}"
        ;;
    vendor/lib64/libwvhidl.so|vendor/lib64/mediadrm/libwvdrmengine.so)
        "${PATCHELF}" --replace-needed "libprotobuf-cpp-lite.so" "libprotobuf-cpp-lite-v29.so" "${2}"
        ;;
    # New libstdc++.so target name
    vendor/bin/gx_fpd|vendor/lib/libchromaflash.so|vendor/lib/libmmcamera_hdr_gb_lib.so|vendor/lib/liboptizoom.so|vendor/lib/libseemore.so|vendor/lib/libtrueportrait.so|vendor/lib/libtsvideoprocess.so|vendor/lib/libubifocus.so|vendor/lib/libFNVfbEngineHAL.so|vendor/lib64/hw/gxfingerprint.default.so|vendor/lib64/hw/fingerprint.msm8996.so|vendor/lib64/libfp_client.so|vendor/lib64/libfpnav.so|vendor/lib64/libfpservice.so)
        "${PATCHELF_0_17_2}" --replace-needed "libstdc++.so" "libstdc++_vendor.so" "${2}"
        ;;
    # Use libutils-v33 for pm-service
    vendor/bin/pm-service)
        grep -q libutils-v33.so "${2}" || "${PATCHELF}" --add-needed "libutils-v33.so" "${2}"
        ;;
    # Use libhidlbase-v32 for select Android P blobs
    system/lib64/com.qualcomm.qti.ant@1.0.so|vendor/bin/hw/vendor.display.color@1.0-service|vendor/lib64/hw/com.qualcomm.qti.ant@1.0-impl.so)
        "${PATCHELF}" --replace-needed "libhidlbase.so" "libhidlbase-v32.so" "${2}"
        ;;
    # Use lineage radio config wrapper
    vendor/lib64/libril-qc-hal-qmi.so)
        for v in 1.{0..2}; do
            sed -i "s|android.hardware.radio.config@${v}.so|android.hardware.radio.c_shim@${v}.so|g" "${2}"
        done
        ;;
    esac
}

# Initialize the helper
setup_vendor "${DEVICE}" "${VENDOR}" "${ANDROID_ROOT}" false "${CLEAN_VENDOR}"

extract "${MY_DIR}/proprietary-files.txt" "${SRC}" "${KANG}" --section "${SECTION}"

"${MY_DIR}/setup-makefiles.sh"
