//
//  Wallpaper.swift
//  Wallpaper
//
//  Created by moyanxinxu on 2026/10/23.
//

import AppKit

let ImageFormat = ["jpg", "jpeg", "png"]

func setupWallpaperForAllScreen(_ url: URL) throws {
    guard try isFileExisted(at: url) else {
        throw AppError.unableGetTodayWallpaper
    }

    let workspace = NSWorkspace.shared
    for screen in NSScreen.screens {
        try workspace.setDesktopImageURL(url, for: screen)
    }
}

func getTodayWallpaperUrl() throws -> URL? {
    let todayDiectory = try getTodayDirectory()
    let files = try getFiles(in: todayDiectory)

    guard
        let todayWallpaperUrl = files.first(
            where: { ImageFormat.contains($0.pathExtension.lowercased()) })
    else {
        return nil
    }

    return todayWallpaperUrl
}
