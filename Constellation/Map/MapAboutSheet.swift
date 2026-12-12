import SwiftUI

/// App information and map-data attribution, kept out of the full-screen map.
struct MapAboutSheet: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Nibiru.Space.l) {
                Text("Despre Constellation")
                    .nibiruDisplay(26)

                Text("Constellation te ajută să rămâi aproape de prietenii tăi la festival, chiar și fără semnal.")
                    .font(.system(size: 15))
                    .foregroundStyle(Nibiru.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: Nibiru.Space.m) {
                    NibiruCaption(text: "Cum funcționează")
                    layer("Ultima poziție GPS prin Bluetooth", systemImage: "location.fill")
                    layer("Cald/rece prin Bluetooth", systemImage: "antenna.radiowaves.left.and.right")
                    layer("Săgeată UWB pentru ultimii metri", systemImage: "location.north.fill")
                    layer("Mesaje offline, din telefon în telefon", systemImage: "bubble.left.and.bubble.right.fill")
                }

                VStack(alignment: .leading, spacing: Nibiru.Space.s) {
                    NibiruCaption(text: "Confidențialitate")
                    Text("Locația ta o văd doar stelele tale. Telefoanele străine o duc mai departe, dar n-o pot citi.")
                        .font(.system(size: 13))
                        .foregroundStyle(Nibiru.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: Nibiru.Space.s) {
                    NibiruCaption(text: "Date geografice")
                    Text("Drumurile și împrejurimile NIBIRU sunt desenate din date OpenStreetMap.")
                        .font(.system(size: 13))
                        .foregroundStyle(Nibiru.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    Link("© OpenStreetMap contributors · ODbL 1.0",
                         destination: URL(string: "https://www.openstreetmap.org/copyright")!)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Nibiru.pink)
                }
                .padding(Nibiru.Space.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Nibiru.card, in: .rect(cornerRadius: Nibiru.Radius.base))
            }
            .padding(Nibiru.Space.xl)
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Nibiru.surface)
    }

    private func layer(_ title: String, systemImage: String) -> some View {
        HStack(spacing: Nibiru.Space.m) {
            Image(systemName: systemImage)
                .foregroundStyle(Nibiru.pink)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Nibiru.text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
