#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Telegram Account Management CLI & Automation Tool
Designed for AI agent automation and account administration.

Default App Credentials:
  API ID:   30286894
  API HASH: faf2ada61aff094ebbccfc9bce0cfc5c
  Session:  tgarchiver2026
"""

import sys
import os
import json
import asyncio
import argparse
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional, List, Dict, Any

# Ensure UTF-8 output encoding across Windows consoles
try:
    if sys.stdout and hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if sys.stderr and hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

from telethon import TelegramClient, errors, functions, types
from telethon.tl.types import (
    User, Chat, Channel, PeerUser, PeerChat, PeerChannel,
    InputFolderPeer, ChannelParticipantsAdmins
)
from telethon.utils import get_display_name

# Default configuration
DEFAULT_API_ID = int(os.environ.get("TG_API_ID", 30286894))
DEFAULT_API_HASH = os.environ.get("TG_API_HASH", "faf2ada61aff094ebbccfc9bce0cfc5c")
DEFAULT_SESSION_NAME = os.environ.get("TG_SESSION_NAME", "tgarchiver2026")
AUTH_STATE_FILE = Path(__file__).resolve().parent / f".{DEFAULT_SESSION_NAME}_auth_state.json"


def get_client(session: str = DEFAULT_SESSION_NAME, api_id: int = DEFAULT_API_ID, api_hash: str = DEFAULT_API_HASH) -> TelegramClient:
    session_path = Path(session)
    if not session_path.is_absolute():
        session_path = Path(__file__).resolve().parent / session
    return TelegramClient(str(session_path), api_id, api_hash)


def output_result(data: Any, is_json: bool = False, error: Optional[str] = None):
    if is_json:
        payload = {"status": "error" if error else "ok"}
        if error:
            payload["error"] = error
        else:
            payload["data"] = data
        print(json.dumps(payload, ensure_ascii=False, indent=2, default=str))
    else:
        if error:
            print(f"❌ Error: {error}", file=sys.stderr)
        else:
            if isinstance(data, str):
                print(data)
            elif isinstance(data, (dict, list)):
                print(json.dumps(data, ensure_ascii=False, indent=2, default=str))
            else:
                print(str(data))


def save_auth_state(data: dict):
    try:
        with open(AUTH_STATE_FILE, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
    except Exception as e:
        sys.stderr.write(f"Warning: Failed to save auth state: {e}\n")


def load_auth_state() -> dict:
    if AUTH_STATE_FILE.exists():
        try:
            with open(AUTH_STATE_FILE, "r", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return {}
    return {}


def clear_auth_state():
    if AUTH_STATE_FILE.exists():
        try:
            AUTH_STATE_FILE.unlink()
        except Exception:
            pass


async def resolve_chat(client: TelegramClient, target: str):
    """Resolves chat by ID or username safely, refreshing dialogs if needed."""
    try:
        if target.startswith("-100") or (target.startswith("-") and target[1:].isdigit()) or target.isdigit():
            chat_id = int(target)
            return await client.get_entity(chat_id)
    except Exception:
        pass

    try:
        return await client.get_entity(target)
    except Exception:
        # If peer not cached, load recent dialogs to cache peers
        await client.get_dialogs(limit=100)
        try:
            if target.startswith("-100") or (target.startswith("-") and target[1:].isdigit()) or target.isdigit():
                return await client.get_entity(int(target))
            return await client.get_entity(target)
        except Exception as e:
            raise ValueError(f"Could not resolve entity '{target}': {e}")


def get_entity_type(entity) -> str:
    if isinstance(entity, Channel):
        return "channel" if entity.broadcast else "supergroup"
    elif isinstance(entity, Chat):
        return "group"
    elif isinstance(entity, User):
        return "bot" if entity.bot else "user"
    return "unknown"


# ==========================================================
# Auth Commands
# ==========================================================

async def cmd_auth_status(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        is_auth = await client.is_user_authorized()
        if not is_auth:
            output_result({"authorized": False, "message": "Session is not logged in."}, is_json=args.json)
            return

        me = await client.get_me()
        user_info = {
            "authorized": True,
            "id": me.id,
            "first_name": me.first_name,
            "last_name": me.last_name,
            "username": me.username,
            "phone": me.phone,
            "is_bot": me.bot,
            "is_premium": getattr(me, "premium", False),
            "session_file": f"{args.session}.session"
        }
        if args.json:
            output_result(user_info, is_json=True)
        else:
            print(f"✅ Authorized as: {get_display_name(me)} (@{me.username or 'No username'})")
            print(f"   User ID: {me.id} | Phone: +{me.phone}")
            print(f"   Premium: {getattr(me, 'premium', False)} | Bot: {me.bot}")
    finally:
        await client.disconnect()


async def cmd_auth_send_code(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if await client.is_user_authorized():
            output_result({"message": "Session is already authorized."}, is_json=args.json)
            return

        phone = args.phone.strip().replace(" ", "").replace("-", "")
        if not phone.startswith("+"):
            phone = "+" + phone

        sent_code = await client.send_code_request(phone)
        save_auth_state({
            "phone": phone,
            "phone_code_hash": sent_code.phone_code_hash,
            "timeout": sent_code.timeout
        })

        res = {
            "message": f"Verification code sent to {phone}",
            "phone": phone,
            "phone_code_hash": sent_code.phone_code_hash,
            "timeout": sent_code.timeout
        }
        if args.json:
            output_result(res, is_json=True)
        else:
            print(f"📩 {res['message']}. Please run `auth sign-in --code <code>` once you receive it.")
    finally:
        await client.disconnect()


async def cmd_auth_sign_in(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if await client.is_user_authorized():
            output_result({"message": "Already authorized."}, is_json=args.json)
            return

        state = load_auth_state()
        phone = args.phone or state.get("phone")
        if not phone:
            output_result(None, is_json=args.json, error="Phone number is required (pass --phone or send code first).")
            return

        phone = phone.strip().replace(" ", "").replace("-", "")
        if not phone.startswith("+"):
            phone = "+" + phone

        phone_code_hash = args.hash or state.get("phone_code_hash")

        try:
            await client.sign_in(phone=phone, code=args.code, phone_code_hash=phone_code_hash)
        except errors.SessionPasswordNeededError:
            if args.password:
                await client.sign_in(password=args.password)
            else:
                output_result({"needs_password": True, "message": "Two-Factor Authentication (2FA) password required. Pass --password <pwd>"}, is_json=args.json)
                return

        me = await client.get_me()
        clear_auth_state()
        res = {
            "authorized": True,
            "user_id": me.id,
            "name": get_display_name(me),
            "username": me.username,
            "phone": me.phone
        }
        if args.json:
            output_result(res, is_json=True)
        else:
            print(f"🎉 Successfully signed in as {get_display_name(me)} (@{me.username or 'No username'})")
    finally:
        await client.disconnect()


async def cmd_auth_2fa(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        await client.sign_in(password=args.password)
        me = await client.get_me()
        clear_auth_state()
        res = {
            "authorized": True,
            "user_id": me.id,
            "name": get_display_name(me),
            "username": me.username
        }
        if args.json:
            output_result(res, is_json=True)
        else:
            print(f"🎉 2FA Verified! Signed in as {get_display_name(me)}")
    finally:
        await client.disconnect()


async def cmd_auth_login_interactive(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    print("Starting interactive login...")
    await client.start(phone=args.phone)
    me = await client.get_me()
    clear_auth_state()
    print(f"🎉 Login successful! Authorized as {get_display_name(me)} (@{me.username or 'No username'}, ID: {me.id})")
    await client.disconnect()


async def cmd_auth_logout(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if await client.is_user_authorized():
            await client.log_out()
            clear_auth_state()
            output_result({"message": "Successfully logged out."}, is_json=args.json)
        else:
            output_result({"message": "Session was not authorized."}, is_json=args.json)
    finally:
        await client.disconnect()


# ==========================================================
# Dialogs Management
# ==========================================================

async def cmd_dialogs(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized. Please login first.")
            return

        limit = None if args.limit == 0 else args.limit
        dialogs = await client.get_dialogs(limit=limit)

        results = []
        for d in dialogs:
            entity = d.entity
            entity_type = get_entity_type(entity)

            # Filter by type
            if args.type != "all":
                if args.type == "group":
                    if entity_type not in ("group", "supergroup"):
                        continue
                elif args.type != entity_type:
                    continue

            # Filter by search term
            if args.search:
                query = args.search.lower()
                name = (d.name or "").lower()
                uname = (getattr(entity, "username", "") or "").lower()
                if query not in name and query not in uname and str(d.id) != args.search:
                    continue

            # Filter unread
            if args.unread and d.unread_count == 0:
                continue

            # Filter archived
            if args.archived and not d.archived:
                continue
            if args.active and d.archived:
                continue

            results.append({
                "id": d.id,
                "name": d.name,
                "type": entity_type,
                "username": getattr(entity, "username", None),
                "unread_count": d.unread_count,
                "unread_mentions": d.unread_mentions_count,
                "is_pinned": d.pinned,
                "is_archived": d.archived,
                "date": d.date.isoformat() if d.date else None,
                "message_snippet": (d.message.text[:60] + "...") if d.message and d.message.text else None
            })

        if args.export:
            with open(args.export, "w", encoding="utf-8") as f:
                json.dump(results, f, ensure_ascii=False, indent=2)

        if args.json:
            output_result(results, is_json=True)
        else:
            print(f"Total Dialogs Found: {len(results)}\n" + "-" * 75)
            for r in results:
                uname = f"@{r['username']}" if r['username'] else "No username"
                unread = f" [{r['unread_count']} unread]" if r['unread_count'] > 0 else ""
                archived = " [Archived]" if r['is_archived'] else ""
                pinned = " [Pinned]" if r['is_pinned'] else ""
                print(f"[{r['type'].upper():<10}] ID: {r['id']:<15} {r['name']} ({uname}){unread}{archived}{pinned}")
    finally:
        await client.disconnect()


async def cmd_chat_info(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        full = await client(functions.channels.GetFullChannelRequest(entity)) if isinstance(entity, Channel) else None

        info = {
            "id": entity.id,
            "title": getattr(entity, "title", get_display_name(entity)),
            "username": getattr(entity, "username", None),
            "type": get_entity_type(entity),
            "participants_count": getattr(full.full_chat, "participants_count", None) if full else getattr(entity, "participants_count", None),
            "about": getattr(full.full_chat, "about", None) if full else None,
            "creator": getattr(entity, "creator", False),
            "admin_rights": bool(getattr(entity, "admin_rights", None)),
            "restricted": getattr(entity, "restricted", False),
            "scam": getattr(entity, "scam", False),
            "fake": getattr(entity, "fake", False),
        }
        output_result(info, is_json=args.json)
    finally:
        await client.disconnect()


# ==========================================================
# Leaving & Deleting Chats
# ==========================================================

async def cmd_leave(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        targets = []
        if args.chat:
            targets.append(args.chat)
        if args.chats:
            targets.extend([c.strip() for c in args.chats.split(",") if c.strip()])

        if not targets and not args.bulk_filter:
            output_result(None, is_json=args.json, error="Specify --chat, --chats, or a bulk filter.")
            return

        # Bulk filter if requested
        if args.bulk_filter:
            dialogs = await client.get_dialogs()
            for d in dialogs:
                entity_type = get_entity_type(d.entity)
                if args.bulk_type and args.bulk_type != "all":
                    if args.bulk_type == "group" and entity_type not in ("group", "supergroup"):
                        continue
                    elif args.bulk_type != entity_type:
                        continue
                if args.bulk_filter.lower() in (d.name or "").lower():
                    targets.append(str(d.id))

        results = []
        for target in targets:
            try:
                entity = await resolve_chat(client, target)
                title = getattr(entity, "title", get_display_name(entity))
                entity_type = get_entity_type(entity)

                if args.dry_run:
                    results.append({"chat": target, "title": title, "type": entity_type, "status": "dry-run (would leave)"})
                    continue

                # Leave using delete_dialog
                await client.delete_dialog(entity)
                results.append({"chat": target, "title": title, "type": entity_type, "status": "success"})
            except Exception as e:
                results.append({"chat": target, "status": "failed", "error": str(e)})

        if args.json:
            output_result(results, is_json=True)
        else:
            for r in results:
                status_icon = "✅" if r["status"] == "success" else ("🔍" if "dry-run" in r["status"] else "❌")
                print(f"{status_icon} [{r.get('type', 'chat')}] {r.get('title', r['chat'])}: {r['status']}")
    finally:
        await client.disconnect()


async def cmd_delete_dialog(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        title = getattr(entity, "title", get_display_name(entity))
        await client.delete_dialog(entity, revoke=args.revoke)
        output_result({
            "status": "deleted",
            "chat": args.chat,
            "title": title,
            "revoke": args.revoke
        }, is_json=args.json)
    finally:
        await client.disconnect()


# ==========================================================
# Messages & Chat Interactions
# ==========================================================

async def cmd_get_messages(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        messages = await client.get_messages(
            entity,
            limit=args.limit,
            search=args.search,
            offset_id=args.offset_id or 0
        )

        results = []
        for m in messages:
            sender = m.sender
            results.append({
                "id": m.id,
                "date": m.date.isoformat() if m.date else None,
                "sender_id": m.sender_id,
                "sender_name": get_display_name(sender) if sender else None,
                "text": m.text,
                "has_media": bool(m.media),
                "media_type": type(m.media).__name__ if m.media else None,
                "reply_to_msg_id": m.reply_to_msg_id if m.reply_to else None,
                "views": m.views,
                "forwards": m.forwards
            })

        if args.json:
            output_result(results, is_json=True)
        else:
            print(f"Fetched {len(results)} messages from {getattr(entity, 'title', get_display_name(entity))}:")
            print("-" * 75)
            for r in reversed(results):
                media_info = f" [{r['media_type']}]" if r['has_media'] else ""
                print(f"[{r['id']}] {r['date']} | {r['sender_name'] or 'Unknown'}: {r['text'] or ''}{media_info}")
    finally:
        await client.disconnect()


async def cmd_send_message(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        msg = await client.send_message(
            entity,
            message=args.text,
            reply_to=args.reply_to,
            file=args.file
        )

        res = {
            "status": "sent",
            "message_id": msg.id,
            "chat": args.chat,
            "date": msg.date.isoformat(),
            "text": msg.text
        }
        output_result(res, is_json=args.json)
    finally:
        await client.disconnect()


async def cmd_delete_messages(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        msg_ids = [int(i.strip()) for i in args.ids.split(",") if i.strip()]
        await client.delete_messages(entity, msg_ids, revoke=args.revoke)

        output_result({
            "status": "deleted",
            "chat": args.chat,
            "count": len(msg_ids),
            "message_ids": msg_ids
        }, is_json=args.json)
    finally:
        await client.disconnect()


# ==========================================================
# Chat Organization (Archive, Pin, Mute, Read)
# ==========================================================

async def cmd_archive(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        folder_id = 1 if args.action == "archive" else 0
        input_peer = await client.get_input_entity(entity)
        await client(functions.folders.EditPeerFoldersRequest(
            folder_peers=[InputFolderPeer(peer=input_peer, folder_id=folder_id)]
        ))
        output_result({
            "status": "success",
            "chat": args.chat,
            "folder": "archived" if folder_id == 1 else "main"
        }, is_json=args.json)
    finally:
        await client.disconnect()


async def cmd_pin(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        await client.pin_dialog(entity, unpin=(args.action == "unpin"))
        output_result({
            "status": "success",
            "chat": args.chat,
            "pinned": args.action == "pin"
        }, is_json=args.json)
    finally:
        await client.disconnect()


async def cmd_mute(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        input_peer = await client.get_input_entity(entity)
        mute_until = datetime(2038, 1, 1, tzinfo=timezone.utc) if args.action == "mute" else datetime(1970, 1, 1, tzinfo=timezone.utc)
        await client(functions.account.UpdateNotifySettingsRequest(
            peer=input_peer,
            settings=types.InputPeerNotifySettings(mute_until=mute_until)
        ))
        output_result({
            "status": "success",
            "chat": args.chat,
            "muted": args.action == "mute"
        }, is_json=args.json)
    finally:
        await client.disconnect()


async def cmd_mark_read(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        await client.send_read_acknowledge(entity)
        output_result({
            "status": "success",
            "chat": args.chat,
            "marked_as_read": True
        }, is_json=args.json)
    finally:
        await client.disconnect()


# ==========================================================
# Export Archive (Telegram Archive Exporter)
# ==========================================================

async def cmd_export_chat(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        entity = await resolve_chat(client, args.chat)
        title = getattr(entity, "title", get_display_name(entity))
        limit = None if args.limit == 0 else args.limit

        out_path = Path(args.output or f"archive_{entity.id}.json")
        messages = []

        print(f"Exporting messages from '{title}' (ID: {entity.id})...", file=sys.stderr)
        async for m in client.iter_messages(entity, limit=limit):
            sender = m.sender
            messages.append({
                "id": m.id,
                "date": m.date.isoformat() if m.date else None,
                "sender_id": m.sender_id,
                "sender_name": get_display_name(sender) if sender else None,
                "text": m.text,
                "media_type": type(m.media).__name__ if m.media else None,
                "reply_to": m.reply_to_msg_id if m.reply_to else None
            })

        export_data = {
            "chat_id": entity.id,
            "chat_title": title,
            "chat_type": get_entity_type(entity),
            "exported_at": datetime.now(timezone.utc).isoformat(),
            "total_messages": len(messages),
            "messages": list(reversed(messages))
        }

        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(export_data, f, ensure_ascii=False, indent=2)

        output_result({
            "status": "success",
            "file": str(out_path.resolve()),
            "total_messages": len(messages),
            "chat_title": title
        }, is_json=args.json)
    finally:
        await client.disconnect()


# ==========================================================
# Contacts
# ==========================================================

async def cmd_contacts(args):
    client = get_client(args.session, args.api_id, args.api_hash)
    await client.connect()
    try:
        if not await client.is_user_authorized():
            output_result(None, is_json=args.json, error="Not authorized.")
            return

        contacts = await client(functions.contacts.GetContactsRequest(hash=0))
        users = contacts.users

        results = []
        for u in users:
            results.append({
                "id": u.id,
                "name": get_display_name(u),
                "username": u.username,
                "phone": u.phone,
                "is_mutual": u.mutual_contact
            })

        if args.json:
            output_result(results, is_json=True)
        else:
            print(f"Total Contacts: {len(results)}\n" + "-" * 75)
            for c in results:
                uname = f"@{c['username']}" if c['username'] else "No username"
                print(f"ID: {c['id']:<15} {c['name']} ({uname}) | Phone: +{c['phone'] or 'N/A'}")
    finally:
        await client.disconnect()


# ==========================================================
# CLI Arguments Parser
# ==========================================================

def create_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Telegram Account Automation CLI (tgarchiver2026)",
        formatter_class=argparse.ArgumentDefaultsHelpFormatter
    )

    # Global options
    parser.add_argument("--api-id", type=int, default=DEFAULT_API_ID, help="Telegram API ID")
    parser.add_argument("--api-hash", type=str, default=DEFAULT_API_HASH, help="Telegram API Hash")
    parser.add_argument("--session", type=str, default=DEFAULT_SESSION_NAME, help="Session file name or path")
    parser.add_argument("--json", action="store_true", help="Format all output as JSON for machine/agent parsing")

    subparsers = parser.add_subparsers(dest="subcommand", help="Available subcommands")

    # --- auth group ---
    p_auth = subparsers.add_parser("auth", help="Authentication and session management")
    auth_subs = p_auth.add_subparsers(dest="auth_action", required=True)

    auth_subs.add_parser("status", help="Check current session login status")
    p_auth_send = auth_subs.add_parser("send-code", help="Request SMS/Telegram login code")
    p_auth_send.add_argument("--phone", required=True, help="Phone number in international format (+...)")

    p_auth_sign = auth_subs.add_parser("sign-in", help="Sign in with phone and received code")
    p_auth_sign.add_argument("--code", required=True, help="Verification code received")
    p_auth_sign.add_argument("--phone", help="Phone number (optional if sent previously)")
    p_auth_sign.add_argument("--hash", help="Phone code hash (optional if sent previously)")
    p_auth_sign.add_argument("--password", help="2FA password if enabled")

    p_auth_2fa = auth_subs.add_parser("2fa", help="Submit 2FA password")
    p_auth_2fa.add_argument("--password", required=True, help="Two-step verification password")

    p_auth_login = auth_subs.add_parser("login-interactive", help="Start interactive terminal login")
    p_auth_login.add_argument("--phone", help="Phone number")

    auth_subs.add_parser("logout", help="Log out from Telegram and terminate session")

    # --- dialogs / list ---
    p_dialogs = subparsers.add_parser("dialogs", aliases=["list"], help="List dialogs (channels, groups, users)")
    p_dialogs.add_argument("--type", "-t", choices=["all", "channel", "group", "supergroup", "user", "bot"], default="all")
    p_dialogs.add_argument("--limit", "-n", type=int, default=100, help="Maximum dialogs to return (0 for all)")
    p_dialogs.add_argument("--search", "-s", type=str, help="Filter by name or username")
    p_dialogs.add_argument("--unread", action="store_true", help="Show unread dialogs only")
    p_dialogs.add_argument("--archived", action="store_true", help="Show archived dialogs only")
    p_dialogs.add_argument("--active", action="store_true", help="Show active (non-archived) dialogs only")
    p_dialogs.add_argument("--export", type=str, help="Save dialogs list to JSON file path")

    # --- chat-info ---
    p_info = subparsers.add_parser("chat-info", help="Get full information about a specific chat or user")
    p_info.add_argument("--chat", required=True, help="Chat ID, @username, or phone number")

    # --- leave ---
    p_leave = subparsers.add_parser("leave", help="Leave one or multiple groups / channels")
    p_leave.add_argument("--chat", help="Single chat ID or @username to leave")
    p_leave.add_argument("--chats", help="Comma-separated chat IDs/usernames")
    p_leave.add_argument("--bulk-filter", help="Filter substring in title to bulk leave matching chats")
    p_leave.add_argument("--bulk-type", choices=["all", "channel", "group", "supergroup"], default="channel")
    p_leave.add_argument("--dry-run", action="store_true", help="Simulate leave without actually leaving")

    # --- delete-dialog ---
    p_del_dlg = subparsers.add_parser("delete-dialog", help="Delete a dialog / chat history")
    p_del_dlg.add_argument("--chat", required=True, help="Chat ID or @username")
    p_del_dlg.add_argument("--revoke", action="store_true", help="Delete for both sides if private chat")

    # --- messages ---
    p_msg = subparsers.add_parser("messages", help="Fetch or search messages in a chat")
    p_msg.add_argument("--chat", required=True, help="Chat ID or @username")
    p_msg.add_argument("--limit", "-n", type=int, default=20, help="Number of messages to retrieve")
    p_msg.add_argument("--search", "-s", type=str, help="Search query within chat")
    p_msg.add_argument("--offset-id", type=int, help="Offset message ID")

    # --- send ---
    p_send = subparsers.add_parser("send", help="Send a message to a chat or user")
    p_send.add_argument("--chat", required=True, help="Chat ID or @username")
    p_send.add_argument("--text", required=True, help="Message text")
    p_send.add_argument("--reply-to", type=int, help="Message ID to reply to")
    p_send.add_argument("--file", help="Path to file/photo/media to attach")

    # --- delete-messages ---
    p_del_msg = subparsers.add_parser("delete-messages", help="Delete specific messages from a chat")
    p_del_msg.add_argument("--chat", required=True, help="Chat ID or @username")
    p_del_msg.add_argument("--ids", required=True, help="Comma-separated message IDs (e.g. 101,102)")
    p_del_msg.add_argument("--revoke", action="store_true", default=True, help="Delete for everyone")

    # --- archive / unarchive ---
    p_arch = subparsers.add_parser("archive", help="Move chat to archive")
    p_arch.add_argument("--chat", required=True, help="Chat ID or @username")
    p_arch.set_defaults(action="archive")

    p_unarch = subparsers.add_parser("unarchive", help="Move chat out of archive to main list")
    p_unarch.add_argument("--chat", required=True, help="Chat ID or @username")
    p_unarch.set_defaults(action="unarchive")

    # --- pin / unpin ---
    p_pin = subparsers.add_parser("pin", help="Pin a dialog")
    p_pin.add_argument("--chat", required=True, help="Chat ID or @username")
    p_pin.set_defaults(action="pin")

    p_unpin = subparsers.add_parser("unpin", help="Unpin a dialog")
    p_unpin.add_argument("--chat", required=True, help="Chat ID or @username")
    p_unpin.set_defaults(action="unpin")

    # --- mute / unmute ---
    p_mute = subparsers.add_parser("mute", help="Mute notifications for a chat")
    p_mute.add_argument("--chat", required=True, help="Chat ID or @username")
    p_mute.set_defaults(action="mute")

    p_unmute = subparsers.add_parser("unmute", help="Unmute notifications for a chat")
    p_unmute.add_argument("--chat", required=True, help="Chat ID or @username")
    p_unmute.set_defaults(action="unmute")

    # --- mark-read ---
    p_read = subparsers.add_parser("mark-read", help="Mark all messages in a chat as read")
    p_read.add_argument("--chat", required=True, help="Chat ID or @username")

    # --- export ---
    p_exp = subparsers.add_parser("export", help="Export chat history to JSON file")
    p_exp.add_argument("--chat", required=True, help="Chat ID or @username")
    p_exp.add_argument("--output", "-o", help="Output file path (default: archive_<chat_id>.json)")
    p_exp.add_argument("--limit", "-n", type=int, default=100, help="Number of messages to export (0 for all)")

    # --- contacts ---
    subparsers.add_parser("contacts", help="List user contacts")

    return parser


def main():
    parser = create_parser()
    args = parser.parse_args()

    if not args.subcommand:
        parser.print_help()
        sys.exit(0)

    try:
        if args.subcommand == "auth":
            if args.auth_action == "status":
                asyncio.run(cmd_auth_status(args))
            elif args.auth_action == "send-code":
                asyncio.run(cmd_auth_send_code(args))
            elif args.auth_action == "sign-in":
                asyncio.run(cmd_auth_sign_in(args))
            elif args.auth_action == "2fa":
                asyncio.run(cmd_auth_2fa(args))
            elif args.auth_action == "login-interactive":
                asyncio.run(cmd_auth_login_interactive(args))
            elif args.auth_action == "logout":
                asyncio.run(cmd_auth_logout(args))
        elif args.subcommand in ("dialogs", "list"):
            asyncio.run(cmd_dialogs(args))
        elif args.subcommand == "chat-info":
            asyncio.run(cmd_chat_info(args))
        elif args.subcommand == "leave":
            asyncio.run(cmd_leave(args))
        elif args.subcommand == "delete-dialog":
            asyncio.run(cmd_delete_dialog(args))
        elif args.subcommand == "messages":
            asyncio.run(cmd_get_messages(args))
        elif args.subcommand == "send":
            asyncio.run(cmd_send_message(args))
        elif args.subcommand == "delete-messages":
            asyncio.run(cmd_delete_messages(args))
        elif args.subcommand in ("archive", "unarchive"):
            asyncio.run(cmd_archive(args))
        elif args.subcommand in ("pin", "unpin"):
            asyncio.run(cmd_pin(args))
        elif args.subcommand in ("mute", "unmute"):
            asyncio.run(cmd_mute(args))
        elif args.subcommand == "mark-read":
            asyncio.run(cmd_mark_read(args))
        elif args.subcommand == "export":
            asyncio.run(cmd_export_chat(args))
        elif args.subcommand == "contacts":
            asyncio.run(cmd_contacts(args))
    except errors.FloodWaitError as e:
        output_result(None, is_json=args.json, error=f"Telegram FloodWaitError: Please wait {e.seconds} seconds before retrying.")
        sys.exit(1)
    except Exception as e:
        output_result(None, is_json=args.json, error=str(e))
        sys.exit(1)


if __name__ == "__main__":
    main()
