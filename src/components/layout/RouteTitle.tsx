import { useEffect, useRef, useState } from 'react'
import { useLocation } from 'react-router'

const SITE = 'StayNear'
const HOME_TITLE = 'StayNear — Find a place. Feel at home.'

/**
 * Names the browser tab after the page's main heading, and tells screen readers which
 * page opened after an in-app navigation. Watching the heading covers lazy pages and
 * headings that change once data loads, such as a listing's name.
 */
export function RouteTitle() {
  const { pathname } = useLocation()
  const [announcement, setAnnouncement] = useState('')
  const navigated = useRef(false)
  const first = useRef(true)

  useEffect(() => {
    if (first.current) first.current = false
    else navigated.current = true
  }, [pathname])

  useEffect(() => {
    const update = () => {
      const heading = document.querySelector('main h1')?.textContent?.trim()
      const title = pathname === '/' || !heading ? HOME_TITLE : `${heading} · ${SITE}`
      if (document.title === title) return
      document.title = title
      if (navigated.current && heading) setAnnouncement(heading)
    }
    update()
    const observer = new MutationObserver(update)
    observer.observe(document.body, { childList: true, subtree: true, characterData: true })
    return () => observer.disconnect()
  }, [pathname])

  return (
    <p className="sr-only" aria-live="polite" aria-atomic="true">
      {announcement}
    </p>
  )
}
