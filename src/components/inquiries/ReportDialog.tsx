import { zodResolver } from '@hookform/resolvers/zod'
import { useId, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { toast } from 'sonner'
import { z } from 'zod'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { Textarea } from '@/components/ui/input'
import { REPORT_REASONS } from '@/constants/moderation'
import { services } from '@/services'
import type { ReportReason, ReportTarget } from '@/types'
import { cn } from '@/utils/cn'

const schema = z.object({
  reason: z.enum(REPORT_REASONS.map((r) => r.value) as [ReportReason, ...ReportReason[]], {
    error: 'Choose what went wrong.',
  }),
  details: z
    .string()
    .trim()
    .min(10, 'Add a few details (at least 10 characters).')
    .max(1000, 'Keep it under 1,000 characters.'),
})

type ReportForm = z.infer<typeof schema>

interface ReportDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  targetType: ReportTarget
  targetId: string
  targetName: string
  reporterId: string
}

export function ReportDialog({ open, onOpenChange, targetType, targetId, targetName, reporterId }: ReportDialogProps) {
  const id = useId()
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, reset, control } = useForm<ReportForm>({
    resolver: zodResolver(schema),
    defaultValues: { details: '' },
  })
  const { errors, isSubmitting } = formState
  const selected = useWatch({ control, name: 'reason' })

  async function submit(values: ReportForm) {
    setSubmitError(null)
    try {
      await services.reports.create({ targetType, targetId, reporterId, reason: values.reason, details: values.details })
      reset()
      onOpenChange(false)
      toast.success('Report sent', { description: 'Our team will look into it. Thank you for keeping StayNear safe.' })
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your report wasn’t sent. Try again.')
    }
  }

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent
        eyebrow={targetName}
        title="Report this listing"
        description="Reports are private. The owner won’t see who sent them."
        footer={
          <>
            <Button variant="ghost" onClick={() => onOpenChange(false)}>
              Cancel
            </Button>
            <Button type="submit" form={`${id}-form`} variant="danger" loading={isSubmitting}>
              Send report
            </Button>
          </>
        }
      >
        <form id={`${id}-form`} onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
          <fieldset aria-describedby={errors.reason ? `${id}-reason-error` : undefined}>
            <legend className="field-label mb-2">What went wrong?</legend>
            <div className="flex flex-col gap-2">
              {REPORT_REASONS.map((reason) => (
                <label
                  key={reason.value}
                  className={cn(
                    'flex cursor-pointer gap-3 rounded-sm border px-3 py-2.5 transition-colors',
                    selected === reason.value ? 'border-navy-800 bg-lavender/60' : 'border-line hover:bg-page',
                  )}
                >
                  <input type="radio" value={reason.value} {...register('reason')} className="mt-1 accent-navy-800" />
                  <span>
                    <span className="block text-sm font-medium text-ink">{reason.label}</span>
                    <span className="block text-xs text-muted">{reason.hint}</span>
                  </span>
                </label>
              ))}
            </div>
            {errors.reason && (
              <p id={`${id}-reason-error`} className="mt-1.5 text-xs text-danger">
                {errors.reason.message}
              </p>
            )}
          </fieldset>
          <div className="flex flex-col gap-1.5">
            <label htmlFor={`${id}-details`} className="field-label">
              Details
            </label>
            <Textarea
              id={`${id}-details`}
              rows={4}
              placeholder="What happened, and when?"
              aria-invalid={!!errors.details}
              aria-describedby={errors.details ? `${id}-details-error` : undefined}
              {...register('details')}
            />
            {errors.details && (
              <p id={`${id}-details-error`} className="text-xs text-danger">
                {errors.details.message}
              </p>
            )}
          </div>
          {submitError && (
            <p role="alert" className="rounded-sm bg-danger-soft px-3 py-2 text-sm text-danger">
              {submitError}
            </p>
          )}
        </form>
      </DialogContent>
    </Dialog>
  )
}
