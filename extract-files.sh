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
    system_ext/etc/permissions/qcrilhook.xml|system_ext/etc/permissions/lpa.xml|system_ext/etc/permissions/telephonyservice.xml)
        sed -i "s/\/system\/framework\//\/system\/system_ext\/framework\//g" "${2}"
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
    # Correct VZW IMS library location
    vendor/etc/permissions/qti-vzw-ims-internal.xml)
        sed -i "s|/system/vendor/framework/qti-vzw-ims-internal.jar|/vendor/framework/qti-vzw-ims-internal.jar|g" "${2}"
        ;;
    # Correct android.hidl.manager@1.0-java jar name
    vendor/etc/permissions/qti_libpermissions.xml)
        sed -i "s|name=\"android.hidl.manager-V1.0-java|name=\"android.hidl.manager@1.0-java|g" "${2}"
        ;;
    # Shim libbase LogMessage functions
    vendor/bin/imsrcsd|vendor/lib64/lib-uceservice.so)
        grep -q "libbase_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbase_shim.so" "${2}"
        ;;
    # Shim libui GraphicBuffer lock functions
    system_ext/lib/lib-imsvideocodec.so|system_ext/lib64/lib-imsvideocodec.so|vendor/lib/libFNVfbEngineHAL.so|vendor/lib/libZEffectLib.so)
        grep -q "libui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libui_shim.so" "${2}"
        ;;
    # Shim libgui GraphicBufferProducer functions
    system_ext/lib64/lib-imsvt.so)
        grep -q "libgui_shim.so" "${2}" || "${PATCHELF}" --add-needed "libgui_shim.so" "${2}"
        ;;
    # Patch service.bootanim.exit in camera HAL
    vendor/lib/hw/camera.msm8996.so)
        sed -i "s/service.bootanim.exit/service.bootanim.zzzz/g" "${2}"
        ;;
    # Patch blobs for VNDK
    vendor/lib/libFNVfbEngineHAL.so)
        "${PATCHELF}" --remove-needed "libandroid.so" "${2}"
        ;;
    vendor/lib64/lib-dplmedia.so)
        "${PATCHELF}" --remove-needed "libmedia.so" "${2}"
        ;;
    vendor/bin/gx_fpd)
        "${PATCHELF}" --remove-needed "libunwind.so" "${2}"
        "${PATCHELF}" --remove-needed "libbacktrace.so" "${2}"
        grep -q "libbinder_shim.so" "${2}" || "${PATCHELF}" --add-needed "libbinder_shim.so" "${2}"
        ;;
    vendor/lib64/hw/fingerprint.msm8996.so)
        "${PATCHELF}" --remove-needed "libandroid_runtime.so" "${2}"
        ;;
    # Patch and hex edit libril-qc-qmi-1.so for legacy support
    vendor/lib64/libril-qc-qmi-1.so)
        # Provide libcutils string functions
        grep -q "libcutils_shim.so" "${2}" || "${PATCHELF}" --add-needed "libcutils_shim.so" "${2}"
        # Patch signal strength crashing: qcril_qmi_nas_send_known_gw_signal_strength
        sed -i 's|\xfc\x0f\x1e\xf8\xfd\x7b\x01\xa9|\x00\x00\x80\xd2\xc0\x03\x5f\xd6|' "${2}"
        # Expand android::Parcel stack frame
        sed -i 's|\xff\x43\x03\xd1\xfd\x7b\x0c\xa9\xfd\x03\x03\x91\x48\xd0\x3b\xd5\x08\x15\x40\xf9\xa8\x83\x1f\xf8\xe0\x47\x00\xb9|\
            \xff\x43\x04\xd1\xfd\x7b\x10\xa9\xfd\x03\x04\x91\x48\xd0\x3b\xd5\x08\x15\x40\xf9\xa8\x83\x1f\xf8\xe0\x47\x00\xb9|' "${2}"
        # Restore android::Parcel stack frame
        sed -i 's|\xa9\x83\x5f\xf8\x1f\x01\x09\xeb\x81\x00\x00\x54\xfd\x7b\x4c\xa9\xff\x43\x03\x91\xc0\x03\x5f\xd6\xac\x28\xfe\x97|\
            \xa9\x83\x5f\xf8\x1f\x01\x09\xeb\x81\x00\x00\x54\xfd\x7b\x50\xa9\xff\x43\x04\x91\xc0\x03\x5f\xd6\xac\x28\xfe\x97|' "${2}"
        ;;
    # Hex edit libaudcal.so to store acdbdata in new paths
    vendor/lib/libaudcal.so|vendor/lib64/libaudcal.so)
        sed -i "s|/data/vendor/misc/audio/acdbdata/delta/|/data/vendor/audio/acdbdata/delta/\x00\x00\x00\x00\x00|g" "${2}"
        ;;
    # Fix soname for Vulkan libraries
    vendor/lib/hw/vulkan.msm8996.so|vendor/lib64/hw/vulkan.msm8996.so)
        "${PATCHELF}" --set-soname "vulkan.msm8996.so" "${2}"
        ;;
    # Fix protobuf missing symbol
    vendor/lib64/libwvhidl.so|vendor/lib/mediadrm/libwvdrmengine.so|vendor/lib64/mediadrm/libwvdrmengine.so)
        "${PATCHELF}" --replace-needed "libprotobuf-cpp-lite.so" "libprotobuf-cpp-lite-v28.so" "${2}"
        ;;
    vendor/lib64/libsettings.so)
        "${PATCHELF}" --replace-needed "libprotobuf-cpp-full.so" "libprotobuf-cpp-full-v28.so" "${2}"
        ;;
    # New libstdc++.so target name
    vendor/bin/gx_fpd|vendor/lib/libchromaflash.so|vendor/lib/libmmcamera_hdr_gb_lib.so|vendor/lib/liboptizoom.so|vendor/lib/libseemore.so|vendor/lib/libtrueportrait.so|vendor/lib/libtsvideoprocess.so|vendor/lib/libubifocus.so|vendor/lib/libFNVfbEngineHAL.so|vendor/lib64/hw/gxfingerprint.default.so|vendor/lib64/hw/fingerprint.msm8996.so|vendor/lib64/libfp_client.so|vendor/lib64/libfpnav.so|vendor/lib64/libfpservice.so)
        "${PATCHELF}" --replace-needed "libstdc++.so" "libstdc++_vendor.so" "${2}"
        ;;
    # Use libutils-v33 for pm-service
    vendor/bin/pm-service)
        grep -q libutils-v33.so "${2}" || "${PATCHELF}" --add-needed "libutils-v33.so" "${2}"
        ;;
    # Use libhidlbase-v32 for select Android P blobs
    system/lib*/com.qualcomm.qti.ant@1.0.so|system_ext/lib/com.qualcomm.qti.imscmservice@1.0.so|system_ext/lib/vendor.qti.imsrtpservice@1.0.so|system_ext/lib64/com.qualcomm.qti.imscmservice@1.0.so|system_ext/lib64/lib-imsvt.so|vendor/bin/ATFWD-daemon|vendor/bin/hw/vendor.display.color@1.0-service|vendor/bin/ims_rtp_daemon|vendor/lib64/hw/com.qualcomm.qti.ant@1.0-impl.so|vendor/lib64/lib-imsrcs-v2.so|vendor/lib64/lib-uceservice.so|vendor/lib64/libril-qc-qmi-1.so)
        "${PATCHELF}" --replace-needed "libhidlbase.so" "libhidlbase-v32.so" "${2}"
        ;;
    esac
}

# Initialize the helper
setup_vendor "${DEVICE}" "${VENDOR}" "${ANDROID_ROOT}" false "${CLEAN_VENDOR}"

extract "${MY_DIR}/proprietary-files.txt" "${SRC}" "${KANG}" --section "${SECTION}"

"${MY_DIR}/setup-makefiles.sh"
