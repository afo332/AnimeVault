import SwiftUI

struct AnimeItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var arabicTitle: String
    var genre: String
    var episodes: Int
    var rating: Double
    var status: WatchStatus
    var notes: String
    var accentHex: String
}

enum WatchStatus: String, CaseIterable, Codable {
    case watching = "أشاهده حالياً"
    case completed = "مكتمل"
    case planToWatch = "قائمة الانتظار"
    
    var color: Color {
        switch self {
        case .watching: return Color(hex: "38BDF8")
        case .completed: return Color(hex: "4ADE80")
        case .planToWatch: return Color(hex: "FBBF24")
        }
    }
}

struct ContentView: View {
    @State private var animes: [AnimeItem] = []
    @State private var searchText = ""
    @State private var selectedFilter: WatchStatus? = nil
    @State private var showingAddSheet = false
    @State private var selectedAnime: AnimeItem? = nil
    
    private let saveKey = "SavedAnimeList_v1"
    
    var filteredAnimes: [AnimeItem] {
        animes.filter { item in
            let matchesSearch = searchText.isEmpty ||
                item.title.localizedCaseInsensitiveContains(searchText) ||
                item.arabicTitle.localizedCaseInsensitiveContains(searchText) ||
                item.genre.localizedCaseInsensitiveContains(searchText)
            let matchesStatus = selectedFilter == nil || item.status == selectedFilter
            return matchesSearch && matchesStatus
        }
    }
    
    var averageRating: String {
        guard !animes.isEmpty else { return "0.0" }
        let avg = animes.map(\.rating).reduce(0, +) / Double(animes.count)
        return String(format: "%.1f", avg)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "090D16"), Color(hex: "131B2E"), Color(hex: "090D16")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        headerStatsCard
                        filterPills
                        
                        if filteredAnimes.isEmpty {
                            emptyStateView
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(filteredAnimes) { anime in
                                    AnimeCardView(anime: anime)
                                        .onTapGesture {
                                            selectedAnime = anime
                                        }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("خزينة الأنمي")
            .searchable(text: $searchText, prompt: "ابحث باسم الأنمي أو التصنيف...")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(
                                LinearGradient(colors: [Color(hex: "A855F7"), Color(hex: "EC4899")], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddEditAnimeView { newAnime in
                    withAnimation(.spring()) {
                        animes.insert(newAnime, at: 0)
                        saveAnimes()
                    }
                }
            }
            .sheet(item: $selectedAnime) { anime in
                AnimeDetailSheet(
                    anime: anime,
                    onUpdate: { updated in
                        if let idx = animes.firstIndex(where: { $0.id == updated.id }) {
                            animes[idx] = updated
                            saveAnimes()
                        }
                    },
                    onDelete: { toDelete in
                        withAnimation {
                            animes.removeAll { $0.id == toDelete.id }
                            saveAnimes()
                        }
                    }
                )
            }
            .onAppear(perform: loadAnimes)
        }
    }
    
    private var headerStatsCard: some View {
        HStack(spacing: 16) {
            StatBox(title: "إجمالي الأعمال", value: "\(animes.count)", icon: "sparkles.tv", gradient: [Color(hex: "6366F1"), Color(hex: "8B5CF6")])
            StatBox(title: "متوسط تقييمك", value: averageRating, icon: "star.fill", gradient: [Color(hex: "F59E0B"), Color(hex: "EF4444")])
            StatBox(title: "مكتملة", value: "\(animes.filter { $0.status == .completed }.count)", icon: "checkmark.seal.fill", gradient: [Color(hex: "10B981"), Color(hex: "06B6D4")])
        }
        .padding(.top, 8)
    }
    
    private var filterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                FilterChip(title: "الكل", isSelected: selectedFilter == nil) {
                    withAnimation { selectedFilter = nil }
                }
                ForEach(WatchStatus.allCases, id: \.self) { status in
                    FilterChip(title: status.rawValue, isSelected: selectedFilter == status) {
                        withAnimation { selectedFilter = status }
                    }
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "film.stack")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("لا توجد نتائج مطابقة")
                .font(.headline)
            Text("اضغط على زر + لإضافة أنمي جديد وتقييمه")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    private func saveAnimes() {
        if let encoded = try? JSONEncoder().encode(animes) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadAnimes() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([AnimeItem].self, from: data) {
            animes = decoded
            return
        }
        animes = [
            AnimeItem(title: "Attack on Titan", arabicTitle: "هجوم العمالقة", genre: "أكشن • غموض • دراما", episodes: 89, rating: 9.8, status: .completed, notes: "حبكة استثنائية وبناء عالم مذهل من البداية للنهاية.", accentHex: "EF4444"),
            AnimeItem(title: "One Piece", arabicTitle: "ون بيس", genre: "مغامرات • فانتازيا • شونين", episodes: 1122, rating: 9.6, status: .watching, notes: "أعظم رحلة مغامرات وبناء شخصيات في عالم الأنمي.", accentHex: "3B82F6"),
            AnimeItem(title: "Frieren: Beyond Journey's End", arabicTitle: "فريرين: ما وراء نهاية الرحلة", genre: "فانتازيا • شريحة من الحياة", episodes: 28, rating: 9.5, status: .completed, notes: "تحفة فنية هادئة ومؤثرة بموسيقى تصويرية ساحرة.", accentHex: "10B981"),
            AnimeItem(title: "Steins;Gate", arabicTitle: "بوابة شتاينز", genre: "خيال علمي • إثارة", episodes: 24, rating: 9.4, status: .planToWatch, notes: "مرشح بقوة للمشاهدة قريباً بسبب تقييمات السفر عبر الزمن.", accentHex: "8B5CF6")
        ]
        saveAnimes()
    }
}

struct StatBox: View {
    let title: String
    let value: String
    let icon: String
    let gradient: [Color]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(.white)
                .padding(8)
                .background(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(.white)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.1), lineWidth: 1)
        )
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    isSelected
                    ? AnyShapeStyle(LinearGradient(colors: [Color(hex: "8B5CF6"), Color(hex: "EC4899")], startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(.ultraThinMaterial)
                )
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(.white.opacity(isSelected ? 0.3 : 0.1), lineWidth: 1)
                )
        }
    }
}

struct AnimeCardView: View {
    let anime: AnimeItem
    
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 14)
                .fill(
                    LinearGradient(
