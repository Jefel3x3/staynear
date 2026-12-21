export interface FaqItem {
  id: string
  question: string
  answer: string[]
}

export interface FaqGroup {
  id: string
  title: string
  items: FaqItem[]
}

/** Help content shown on the Questions page. Plain copy, not demo data. */
export const FAQ: FaqGroup[] = [
  {
    id: 'renters',
    title: 'Renting',
    items: [
      {
        id: 'inquiry',
        question: 'What happens when I send an inquiry?',
        answer: [
          'The owner gets your message, the room you picked, your move-in date and how many people will stay. They also see your renter profile: your occupation, school or workplace and budget.',
          'A chat with the owner opens at the same time, so you can ask questions while they decide. You’ll get a notification when they accept or decline.',
        ],
      },
      {
        id: 'payment',
        question: 'Do I pay through StayNear?',
        answer: [
          'No. StayNear helps you find a place and talk to the owner. Deposits and rent are agreed directly with the owner.',
          'Never send money before you have seen the place and met the owner or caretaker.',
        ],
      },
      {
        id: 'bedspace',
        question: 'What is a bedspace?',
        answer: [
          'You rent one bed in a shared room, and the price is per person. Bathrooms and common areas are usually shared. It is the most affordable option near schools and business districts.',
        ],
      },
      {
        id: 'saved',
        question: 'How do saved places work?',
        answer: [
          'Tap the heart or star on any listing to save it. You’ll find it under Saved places, and you’ll get a notification if a full place opens a room again.',
        ],
      },
    ],
  },
  {
    id: 'verification',
    title: 'Verification and safety',
    items: [
      {
        id: 'verified-badge',
        question: 'What does “Verified” mean?',
        answer: [
          'A verified listing means our team checked the owner’s ID and proof that they own or manage the property. It doesn’t mean we inspected the rooms, so always visit before you pay.',
        ],
      },
      {
        id: 'report',
        question: 'How do I report a listing?',
        answer: [
          'Open the listing and choose “Report this listing”. Tell us what went wrong. Our team reviews every report, and listings with confirmed problems are taken down.',
        ],
      },
      {
        id: 'scam-signs',
        question: 'What are signs of a rental scam?',
        answer: [
          'The owner asks for a reservation fee before any visit, refuses to meet, pushes you to pay through a stranger’s account, or the price is far below others nearby. Report it and stop replying.',
        ],
      },
    ],
  },
  {
    id: 'owners',
    title: 'Listing a place',
    items: [
      {
        id: 'list',
        question: 'How do I list my place?',
        answer: [
          'Create an account and turn on the owner dashboard from your profile. Add your property, its rooms, photos, prices and house rules, then send it for review. Most listings are reviewed within a day.',
        ],
      },
      {
        id: 'rooms',
        question: 'Can I track which rooms are taken?',
        answer: [
          'Yes. Each room has its own price, capacity and status. When you mark a room as available again, renters who saved your place are told about it.',
        ],
      },
      {
        id: 'get-verified',
        question: 'How do I get the verified badge?',
        answer: [
          'From the owner dashboard, open Verification and upload a government ID and a document that shows you own or manage the property, such as a tax declaration or a lease authority.',
        ],
      },
    ],
  },
]
