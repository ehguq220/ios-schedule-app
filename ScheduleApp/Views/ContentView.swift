import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            CalendarTabView()
                .tabItem {
                    Label("캘린더", systemImage: "calendar")
                }

            ScheduleListTabView()
                .tabItem {
                    Label("전체 일정", systemImage: "checklist")
                }
        }
    }
}
