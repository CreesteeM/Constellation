import SwiftUI

/// App information and map-data attribution, kept out of the full-screen map.
struct MapAboutSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Nibiru.Space.l) {
            Text("Despre Constellation")
                .nibiruDisplay(26)

            Text("Constellation te ajută să rămâi aproape de prietenii tăi la festival, chiar și fără semnal.")
                .font(.system(size: 15))
                .foregroundStyle(Nibiru.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Nibiru.Space.s)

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
        .presentationDetents([.medium])
        .presentationBackground(Nibiru.surface)
    }
}
