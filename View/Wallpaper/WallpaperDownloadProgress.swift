//
//  WallpaperDownloadProgress.swift
//  Wallpaper
//
//  Created by 田健翔 on 2026/12/14.
//
import SwiftUI

struct WallpaperDownloadProgress: View {
    let progress: Double?
    let title: String?

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                if let progress {
                    Text(
                        progress, format: .percent.precision(.fractionLength(1))
                    )
                    .font(.system(size: 18))
                    .monospacedDigit()
                } else {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(.quaternary)
                        .frame(width: 30, height: 12)
                        .redacted(reason: .placeholder)
                }

                Spacer()

                if let title {
                    Text(title).font(.system(size: 13))
                } else {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(.quaternary)
                        .frame(width: 60, height: 12)
                        .redacted(reason: .placeholder)
                }

            }

            ProgressView(value: progress)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: 0.25), value: progress)
    }
}

#Preview {
    WallpaperDownloadProgress(progress: nil, title: nil)
}
