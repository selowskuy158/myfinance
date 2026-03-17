import { compare, hash } from "bcryptjs";
import { cookies } from "next/headers";
import { createHmac, timingSafeEqual } from "node:crypto";

import { unauthorized } from "@/lib/api";
import { prisma } from "@/lib/prisma";

const sessionCookieName = "myfinance_session";
const sessionMaxAgeSeconds = 60 * 60 * 24 * 30;

function getSecret() {
    const secret = process.env.APP_SECRET;

    if (!secret || secret.length < 32) {
        throw new Error("APP_SECRET must be set to a random string with at least 32 characters.");
    }

    return secret;
}

function signSession(userId: string, expiresAt: number) {
    return createHmac("sha256", getSecret()).update(`${userId}.${expiresAt}`).digest("hex");
}

function encodeSession(userId: string) {
    const expiresAt = Math.floor(Date.now() / 1000) + sessionMaxAgeSeconds;
    return `${userId}.${expiresAt}.${signSession(userId, expiresAt)}`;
}

function decodeSession(token: string | undefined) {
    if (!token) {
        return null;
    }

    const [userId, expiresAtRaw, signature] = token.split(".");

    if (!userId || !expiresAtRaw || !signature) {
        return null;
    }

    const expiresAt = Number(expiresAtRaw);

    if (!Number.isInteger(expiresAt) || expiresAt <= Math.floor(Date.now() / 1000)) {
        return null;
    }

    const expected = signSession(userId, expiresAt);
    const valid =
        signature.length === expected.length &&
        timingSafeEqual(Buffer.from(signature), Buffer.from(expected));

    return valid ? userId : null;
}

export async function hashPassword(password: string) {
    return await hash(password, 10);
}

export async function verifyPassword(password: string, passwordHash: string) {
    return await compare(password, passwordHash);
}

export async function setAuthSession(userId: string) {
    const cookieStore = await cookies();
    cookieStore.set(sessionCookieName, encodeSession(userId), {
        httpOnly: true,
        sameSite: "lax",
        secure: process.env.NODE_ENV === "production",
        path: "/",
        maxAge: sessionMaxAgeSeconds
    });
}

export async function clearAuthSession() {
    const cookieStore = await cookies();
    cookieStore.delete(sessionCookieName);
}

export async function getSessionUserId() {
    const cookieStore = await cookies();
    return decodeSession(cookieStore.get(sessionCookieName)?.value);
}

export async function getAuthenticatedUser() {
    const userId = await getSessionUserId();

    if (!userId) {
        return null;
    }

    return await prisma.user.findUnique({
        where: { id: userId }
    });
}

export async function requireAuthenticatedUser() {
    const user = await getAuthenticatedUser();

    if (!user) {
        throw unauthorized();
    }

    return user;
}
