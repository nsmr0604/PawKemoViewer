import type { DownloadOutcome } from "../domain/download"
import { t } from "../i18n"

export function downloadResultMessage(outcome: DownloadOutcome): string {
  if (outcome.kind === "error") {
    return t("post.downloadError", { msg: outcome.reason })
  }
  const { cancelled, directory, failed, saved } = outcome.summary
  return cancelled
    ? t("post.downloadCancelled", { saved })
    : t("post.downloadDone", { saved, failed: failed.length, dir: directory })
}

export function downloadFailureDetails(outcome: DownloadOutcome): { host: string; reason: string }[] {
  if (outcome.kind === "error") return []
  return outcome.summary.failed.slice(0, 5).map(({ url, reason }) => {
    try {
      return { host: new URL(url).host, reason }
    } catch {
      return { host: url, reason }
    }
  })
}
