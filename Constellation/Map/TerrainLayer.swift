import SwiftUI

/// The terrain depends only on the camera. Friend and pin updates redraw the overlays.
struct TerrainLayer: View, Equatable {
    let camera: MapTransform

    var body: some View {
        Canvas { context, _ in
            SiteTerrain.draw(in: &context, origin: camera.screen(.zero), k: camera.k)
        }
    }
}
