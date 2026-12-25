import PrepayCore
import SwiftUI

// Date and time rows that open their picker in a sheet. The system's
// DatePicker lets you tap its wheels to type a time, which opens a number pad
// with no way to put it away, over whatever is below it. These never open a
// keyboard, and Done is at the top of the sheet.

struct TimeRow: View {
    let title: String
    let icon: String
    @Binding var minutes: Int
    @State private var open = false

    var body: some View {
        PickerRow(title: title, icon: icon, value: fmtTime(minutes), open: $open)
            .sheet(isPresented: $open) {
                PickerSheet(title: title, detent: .height(320)) { TimeWheels(minutes: $minutes) }
            }
    }
}

struct DateRow: View {
    let title: String
    let icon: String
    @Binding var date: ISODate
    @State private var open = false

    var body: some View {
        PickerRow(title: title, icon: icon, value: fmtFull(date), open: $open)
            .sheet(isPresented: $open) {
                PickerSheet(title: title, detent: .height(500)) {
                    DatePicker(title, selection: Binding(get: { dparse(date) }, set: { date = iso($0) }),
                               displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .padding(.horizontal)
                }
            }
    }
}

private struct PickerRow: View {
    let title: String
    let icon: String
    let value: String
    @Binding var open: Bool

    var body: some View {
        Button {
            hideKeyboard() // one left open by a number box would cover the sheet
            open = true
        } label: {
            HStack {
                Label { Text(title).foregroundStyle(Theme.ink) } icon: { Image(systemName: icon) }
                Spacer()
                Text(value).foregroundStyle(Theme.accent)
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

private struct PickerSheet<Content: View>: View {
    let title: String
    let detent: PresentationDetent
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.paper)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }.fontWeight(.semibold)
                    }
                }
        }
        .tint(Theme.accent)
        .presentationDetents([detent])
        .presentationDragIndicator(.visible)
    }
}

/// Hour, minute and AM/PM wheels over minutes after midnight.
private struct TimeWheels: View {
    @Binding var minutes: Int

    var body: some View {
        HStack(spacing: 0) {
            Picker("Hour", selection: Binding(
                get: { (minutes / 60) % 12 },
                set: { minutes = (minutes / 720) * 720 + $0 * 60 + minutes % 60 }
            )) {
                ForEach(0..<12, id: \.self) { Text("\($0 == 0 ? 12 : $0)").tag($0) }
            }
            Picker("Minute", selection: Binding(
                get: { minutes % 60 },
                set: { minutes = (minutes / 60) * 60 + $0 }
            )) {
                ForEach(0..<60, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
            }
            Picker("AM or PM", selection: Binding(
                get: { minutes / 720 },
                set: { minutes = $0 * 720 + minutes % 720 }
            )) {
                Text("AM").tag(0)
                Text("PM").tag(1)
            }
        }
        .pickerStyle(.wheel)
        .padding(.horizontal)
    }
}
