#include <stdint.h>

extern "C" void _ZN7android13GraphicBuffer4lockEjPPvPiS3_(uint32_t inUsage, void** vaddr,
        int32_t* outBytesPerPixel, int32_t* outBytesPerStride);

extern "C" void _ZN7android13GraphicBuffer4lockEjPPv(uint32_t inUsage, void** vaddr) {
    _ZN7android13GraphicBuffer4lockEjPPvPiS3_(inUsage, vaddr, nullptr, nullptr);
}

// android::Fence::~Fence()
extern "C" void _ZN7android5FenceD1Ev() {
    // no-op, the explicit destructor was replaced with = default;
}
