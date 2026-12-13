import Testing
@testable import Constellation

@MainActor
struct BLEMeshLifecycleTests {
    @Test func stopIsIdempotentAndAllowsRestart() {
        let mesh = BLEMesh()

        mesh.start()
        #expect(mesh.isRunning)

        mesh.stop()
        #expect(!mesh.isRunning)
        #expect(mesh.connectedCount == 0)

        mesh.stop()
        mesh.start()
        #expect(mesh.isRunning)
        mesh.stop()
    }
}
