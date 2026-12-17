import Foundation
import Darwin

public struct MacResources: Sendable, Equatable {
    public enum Pressure: String, Sendable {
        case nominal = "Normale"
        case warning = "Elevata"
        case critical = "Critica"
        case unknown = "Non disponibile"
    }
    public let used: UInt64?
    public let physical: UInt64
    public let swap: UInt64?
    public let pressure: Pressure

    public static func read() -> Self {
        var pressure: Int32 = 0
        var size = MemoryLayout.size(ofValue: pressure)
        let result = sysctlbyname("kern.memorystatus_vm_pressure_level", &pressure, &size, nil, 0)
        let level: Pressure = switch result == 0 ? pressure : 0 {
        case 1: .nominal
        case 2: .warning
        case 4: .critical
        default: .unknown
        }
        var paging = xsw_usage()
        size = MemoryLayout.size(ofValue: paging)
        let swap = sysctlbyname("vm.swapusage", &paging, &size, nil, 0) == 0 ? paging.xsu_used : nil
        let capacity = ProcessInfo.processInfo.physicalMemory
        return Self(used: usedBytes(capacity), physical: capacity, swap: swap, pressure: level)
    }

    private static func usedBytes(_ capacity: UInt64) -> UInt64? {
        var vm = vm_statistics64_data_t()
        let count = MemoryLayout.size(ofValue: vm) / MemoryLayout<integer_t>.size
        var available = mach_msg_type_number_t(count)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let status = withUnsafeMutablePointer(to: &vm) { stats in
            stats.withMemoryRebound(to: integer_t.self, capacity: count) {
                host_statistics64(host, HOST_VM_INFO64, $0, &available)
            }
        }
        guard status == KERN_SUCCESS, available == count else { return nil }
        // Internal resident pages, wired and the physical compressor footprint.
        // Exclude purgeable pages, which macOS can reclaim on demand.
        let internalPages = vm.internal_page_count - min(vm.purgeable_count, vm.internal_page_count)
        let pages = UInt64(internalPages) + UInt64(vm.wire_count) + UInt64(vm.compressor_page_count)
        return min(capacity, pages * UInt64(getpagesize()))
    }

    public static func interval(visible: Bool, generating: Bool, resident: Bool, asleep: Bool) -> Duration? {
        if asleep { return nil }
        if visible { return .seconds(generating ? 1 : 5) }
        if generating { return .seconds(2) }
        return .seconds(resident ? 15 : 30)
    }
}

public extension MacResources {
    static let chip: String = {
        var size = 0
        guard sysctlbyname("machdep.cpu.brand_string", nil, &size, nil, 0) == 0,
              size > 1, size < 1024 else { return "" }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("machdep.cpu.brand_string", &buffer, &size, nil, 0) == 0 else { return "" }
        return String(decoding: buffer.prefix { $0 != 0 }, as: UTF8.self)
    }()
}
