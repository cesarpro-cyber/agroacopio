import PocketBase from "pocketbase"

// Único cliente del SDK oficial. Todo el panel habla con el servidor a través de él.
export const pb = new PocketBase(import.meta.env.VITE_PB_URL || "http://127.0.0.1:8090")

// Varias pantallas piden datos a la vez: evita que el SDK cancele peticiones "duplicadas".
pb.autoCancellation(false)
