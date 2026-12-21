import { create } from 'zustand'

interface UiState {
  menuOpen: boolean
  filtersOpen: boolean
  setMenuOpen: (open: boolean) => void
  setFiltersOpen: (open: boolean) => void
}

/** Panels that can be opened from the header as well as from inside a page. */
export const useUi = create<UiState>((set) => ({
  menuOpen: false,
  filtersOpen: false,
  setMenuOpen: (menuOpen) => set({ menuOpen }),
  setFiltersOpen: (filtersOpen) => set({ filtersOpen }),
}))
