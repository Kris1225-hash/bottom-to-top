import Foundation
import Metal

// Blender checks the system Metal device even when rendering in background.
// A headless process without GPU access must stop before opening Blender.
guard let device=MTLCreateSystemDefaultDevice() else {
    fputs("Blender export needs a Metal device in this session. The existing baked models remain usable.\n",stderr)
    exit(3)
}
print("Blender Metal preflight • \(device.name)")
