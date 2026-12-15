//
//  Home.swift
//  Wallpaper
//
//  Created by moyanxinxu on 2026/10/23.
//

import SwiftUI

struct Home: View {
    var body: some View {
        TodayWallpaperView()
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .frame(minWidth: 256, minHeight: 144)
    }
}

#Preview {
    Home()
}
