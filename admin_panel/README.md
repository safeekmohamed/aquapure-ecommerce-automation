# AquaPure Web Admin Panel (`admin_panel`)

Standalone React (Vite) + Tailwind CSS dashboard connected to Firebase project `aquapure-16fa3`.

## Setup & Run
```powershell
cd c:\dev\AquaPure_Project\admin_panel
npm install
npm run dev
```

## Features
- **Live KPI Cards**: Total Revenue, Live Orders, Approved Dealers, Open Service Tickets.
- **Orders Table (`onSnapshot`)**: Real-time order feed with instant `Placed` -> `Dispatched` -> `Delivered` status updates.
- **Dealers Management**: Real-time list of `users` with `role == 'dealer'` and one-click `Approve` / `Reject` toggle (`dealerApproved` + `isApproved`).
- **Service Desk**: Real-time `service_bookings` table with `Mark Completed` action.
