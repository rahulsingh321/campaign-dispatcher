module ApplicationHelper
  def flash_container_class(type)
    case type.to_sym
    when :notice
      "border-emerald-200 bg-emerald-50 text-emerald-900"
    when :alert
      "border-rose-200 bg-rose-50 text-rose-900"
    else
      "border-slate-200 bg-white text-slate-900"
    end
  end

  def campaign_status_badge_class(status)
    status_badge_class(
      status,
      pending: "border-amber-200 bg-amber-50 text-amber-800",
      processing: "border-sky-200 bg-sky-50 text-sky-800",
      completed: "border-emerald-200 bg-emerald-50 text-emerald-800"
    )
  end

  def campaign_recipient_status_badge_class(status)
    status_badge_class(
      status,
      queued: "border-slate-200 bg-slate-100 text-slate-700",
      sent: "border-emerald-200 bg-emerald-50 text-emerald-800",
      failed: "border-rose-200 bg-rose-50 text-rose-800"
    )
  end

  private

  def status_badge_class(status, classes)
    [
      "inline-flex items-center rounded-full border px-3 py-1 text-xs font-semibold uppercase tracking-[0.18em]",
      classes.fetch(status.to_sym)
    ].join(" ")
  end
end
