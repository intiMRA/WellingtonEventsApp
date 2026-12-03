//
//  Secrets.example.swift
//  WellingtonEvents
//
//  TEMPLATE — this file lives at the repo root and is NOT part of the app target.
//  Setup: copy it to WellingtonEvents/Secrets.swift and fill in the values below.
//  WellingtonEvents/Secrets.swift is gitignored, so the real values never enter git.
//
//  These gate the "report wrong category" relay (a Google Apps Script web app that emails
//  the report). They are NOT mailbox credentials — worst case someone who extracts them can
//  trigger a report email to the support inbox. The token must match the one checked in the
//  Apps Script; rotate both together if needed.
//

import Foundation

enum Secrets {
    static let categoryReportURL = "https://script.google.com/macros/s/REPLACE_WITH_DEPLOYMENT_ID/exec"
    static let categoryReportToken = "REPLACE_WITH_SHARED_TOKEN"
}
