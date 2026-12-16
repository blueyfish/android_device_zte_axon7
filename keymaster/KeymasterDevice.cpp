/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

#define LOG_TAG "android.hardware.keymaster@3.0-impl.axon7"

#include <log/log.h>

#include <AndroidKeymaster3Device.h>
#include <android/hardware/keymaster/3.0/IKeymasterDevice.h>
#include <hardware/hardware.h>
#include <hardware/keymaster0.h>
#include <hardware/keymaster1.h>
#include <hardware/keymaster2.h>
#include <hardware/keymaster_defs.h>
#include <keymaster/soft_keymaster_device.h>

namespace android {
namespace hardware {
namespace keymaster {
namespace V3_0 {
namespace implementation {

extern "C" IKeymasterDevice* HIDL_FETCH_IKeymasterDevice(const char* name) {
    ALOGI("Fetching keymaster device name %s", name);

    if (name && strcmp(name, "softwareonly") == 0) {
        return ::keymaster::ng::CreateKeymasterDevice();
    } else if (!name || strcmp(name, "default") != 0) {
        return nullptr;
    }

    const hw_module_t* mod = nullptr;
    int rc = hw_get_module_by_class(KEYSTORE_HARDWARE_MODULE_ID, nullptr, &mod);
    if (rc) {
        ALOGI("Could not find any keystore module, using software-only implementation.");
        return ::keymaster::ng::CreateKeymasterDevice();
    }

    if (mod->module_api_version == KEYMASTER_MODULE_API_VERSION_1_0) {
        keymaster1_device_t* km1_dev = nullptr;
        rc = keymaster1_open(mod, &km1_dev);
        if (rc) {
            ALOGE("Error %d opening keystore keymaster1 device", rc);
            if (km1_dev) {
                km1_dev->common.close(&km1_dev->common);
            }
            return nullptr;
        }

        // Wrap keymaster1_device_t in SoftKeymasterDevice (which uses SoftKeymasterContext
        // + Keymaster1Engine) and expose it as a keymaster2_device_t to AndroidKeymaster3Device.
        auto soft_km = new ::keymaster::SoftKeymasterDevice(
            new ::keymaster::SoftKeymasterContext);
        keymaster_error_t err = soft_km->SetHardwareDevice(km1_dev);
        if (err != KM_ERROR_OK) {
            ALOGE("Error %d wrapping keymaster1 device in SoftKeymasterDevice", err);
            delete soft_km;
            km1_dev->common.close(&km1_dev->common);
            return nullptr;
        }

        keymaster2_device_t* km2_dev = soft_km->keymaster2_device();
        return ::keymaster::ng::CreateKeymasterDevice(km2_dev);
    }

    // Fallback for KM0 or KM2 if ever present
    if (mod->module_api_version < KEYMASTER_MODULE_API_VERSION_1_0) {
        keymaster0_device_t* dev = nullptr;
        if (keymaster0_open(mod, &dev)) {
            return nullptr;
        }
        return ::keymaster::ng::CreateKeymasterDevice(dev);
    } else {
        keymaster2_device_t* dev = nullptr;
        if (keymaster2_open(mod, &dev)) {
            return nullptr;
        }
        return ::keymaster::ng::CreateKeymasterDevice(dev);
    }
}

}  // namespace implementation
}  // namespace V3_0
}  // namespace keymaster
}  // namespace hardware
}  // namespace android
