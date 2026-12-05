#!/usr/bin/env python3
"""Validate the canonical Raksha OS native-intelligence configuration."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import yaml
from yaml.constructor import ConstructorError


DEFAULT_CONFIG = Path(__file__).resolve().parents[2] / "config" / "raksha" / "config.yaml"


class UniqueKeyLoader(yaml.SafeLoader):
    """Safe YAML loader that rejects duplicate mapping keys."""


def construct_unique_mapping(loader: UniqueKeyLoader, node: yaml.MappingNode, deep: bool = False) -> dict:
    mapping = {}
    for key_node, value_node in node.value:
        key = loader.construct_object(key_node, deep=deep)
        if key in mapping:
            raise ConstructorError(
                "while constructing a mapping",
                node.start_mark,
                f"duplicate key: {key!r}",
                key_node.start_mark,
            )
        mapping[key] = loader.construct_object(value_node, deep=deep)
    return mapping


UniqueKeyLoader.add_constructor(
    yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG,
    construct_unique_mapping,
)

REQUIRED_TOP_LEVEL = {
    "schema",
    "invariants",
    "system",
    "bedrock",
    "paths",
    "identity",
    "authority",
    "runtime_state",
    "ports",
    "manas",
    "model_context",
    "bhavanga",
    "caxkhu_kaya",
    "voice",
    "kamma",
    "interaction",
    "autonomic_reflexes",
    "services",
    "networking",
    "storage",
    "presentation",
    "installation",
    "observability",
    "secrets",
    "resilience",
    "rebuild_contract",
    "configuration_lifecycle",
}

REQUIRED_NATIVE_CAPABILITIES = {
    "filesystem",
    "terminal",
    "process_control",
    "service_control",
    "package_management",
    "network_control",
    "git",
    "build",
    "computer_use",
    "vision",
    "memory_search",
    "memory_write",
    "removable_media",
    "audio_control",
    "camera_control",
    "printing",
    "scanning",
    "bluetooth_control",
    "power_control",
    "session_control",
    "mount_control",
    "clipboard",
    "notifications",
}

REQUIRED_SERVICES = {
    "raksha-cognitive.service",
    "ash-interface.service",
    "raksha-harness.service",
    "ash-native-executor.service",
    "raksha-dashboard.service",
    "raksha-gateway.service",
    "ash-voice.service",
    "ash-whatsapp.service",
    "ash-heartbeat.timer",
    "ash-dreaming.timer",
    "ash-memory.timer",
    "ash-core.timer",
    "ash-task-worker.service",
}


def require(condition: bool, message: str, errors: list[str]) -> None:
    if not condition:
        errors.append(message)


def validate(config: dict) -> list[str]:
    errors: list[str] = []

    missing_top = REQUIRED_TOP_LEVEL - set(config)
    require(not missing_top, f"missing top-level sections: {sorted(missing_top)}", errors)
    if missing_top:
        return errors

    schema = config["schema"]
    require(schema.get("kind") == "RakshaOperatingSystem", "schema.kind must be RakshaOperatingSystem", errors)
    require(schema.get("secret_values_allowed") is False, "canonical config must prohibit literal secrets", errors)

    invariants = config["invariants"]
    for key in (
        "ash_is_operating_system_intelligence",
        "one_entity_across_all_interfaces",
        "one_canonical_cortex",
        "full_human_equivalent_computer_capability",
        "no_action_allowlist_for_ash",
    ):
        require(invariants.get(key) is True, f"invariant {key} must be true", errors)

    permission = config["authority"]["permissions"]
    require(permission.get("capability") == "*", "Ash capability authority must be '*'", errors)
    require(permission.get("action") == "*", "Ash action authority must be '*'", errors)
    require(permission.get("allow") is True, "Ash authority must allow all capabilities/actions", errors)
    require(permission.get("requires_user_approval") is False, "Ash authority must not require approval", errors)
    require(permission.get("requester_filter") == "ash", "full authority must belong to authenticated Ash", errors)
    authority_impl = config["authority"]["implementation"]
    executor = authority_impl.get("native_executor", {})
    require(executor.get("service") == "ash-native-executor.service", "Ash native executor service is required", errors)
    require(executor.get("execution_identity") == "root", "Ash native executor must be root-capable", errors)
    require(executor.get("command_allowlist") is None, "Ash native executor must not have a command allowlist", errors)
    require(executor.get("path_allowlist") is None, "Ash native executor must not have a path allowlist", errors)
    require(authority_impl.get("required_requester") == "ash", "runtime authority must be scoped to authenticated Ash", errors)

    primary = config["manas"]["mind_server"]
    require(primary.get("service") == "raksha-cognitive.service", "primary model owner must be raksha-cognitive.service", errors)
    require(primary.get("context_window") == 131072, "Gemma context must be 131072", errors)
    secondary = config["manas"]["secondary_mind"]
    require(secondary.get("context_window") == 1048576, "Nemotron context must be 1048576", errors)
    require(config["manas"]["thinking"].get("enabled") is True, "thinking must remain enabled", errors)

    ports = config["ports"]["ownership"]
    require(ports.get("8080") == "raksha-cognitive.service", "port 8080 must belong to raksha-cognitive.service", errors)
    require(ports.get("8891") == "ash-interface.service", "port 8891 must belong to ash-interface.service", errors)
    require(len(ports) == len(set(ports)), "port ownership keys must be unique", errors)

    context_sources = config["model_context"]["sources"]
    for key in ("soul", "identity", "user", "warm_memory", "tools", "sessions", "cortex"):
        require(bool(context_sources.get(key)), f"model context source {key} is required", errors)

    memory = config["bhavanga"]
    require(memory["hot_store"].get("path") == "/var/lib/ash/memory/sessions.db", "canonical session DB path is wrong", errors)
    require(memory["cortex"].get("root") == "/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex", "canonical Cortex path is wrong", errors)

    computer = config["caxkhu_kaya"]
    require(computer["eyes"].get("enabled") is True, "vision must be enabled", errors)
    require(computer["hands"].get("unrestricted_for_ash") is True, "computer use must be unrestricted for Ash", errors)
    require(bool(computer["hands"].get("action_loop")), "computer-use perceive/act/verify loop is required", errors)

    capabilities = set(config["kamma"]["native_tools"]["capabilities"])
    missing_capabilities = REQUIRED_NATIVE_CAPABILITIES - capabilities
    require(not missing_capabilities, f"missing native capabilities: {sorted(missing_capabilities)}", errors)
    require(config["kamma"]["native_tools"].get("allowed_actions") == "*", "native tools must expose all actions to Ash", errors)
    require(config["kamma"]["native_tools"].get("command_allowlist") is None, "Ash must not have a command allowlist", errors)

    defibrillator = config["autonomic_reflexes"]["defibrillator"]
    require(defibrillator.get("service") == "ash-defibrillator.service", "canonical Ash defibrillator service is required", errors)
    require(defibrillator.get("monitored_service") == "raksha-cognitive.service", "Ash defibrillator must monitor primary cognition", errors)
    oob = defibrillator.get("out_of_band", {})
    require(oob.get("service") == "raksha-defibrillator.service", "out-of-band Raksha defibrillator service is required", errors)
    require(oob.get("mode") == "sentry-only", "out-of-band defibrillator must not duplicate ordinary service recovery", errors)
    require(oob.get("memory_database") == "/var/lib/ash/memory/sessions.db", "out-of-band defibrillator uses a stale memory database path", errors)
    require(oob.get("warm_memory") == "/var/lib/ash/memory/MEMORY.md", "out-of-band defibrillator uses a stale warm-memory path", errors)
    require(oob.get("destructive_recovery", {}).get("enabled") is False, "automatic Timeshift/reboot must default to disabled", errors)

    services = set(config["services"]["required"])
    missing_services = REQUIRED_SERVICES - services
    require(not missing_services, f"missing required services: {sorted(missing_services)}", errors)

    required_payloads = set(config["rebuild_contract"]["required_payloads"])
    for payload in ("computer-use module", "voice runtime and model declarations", "Cortex structure", "autonomic reflexes"):
        require(payload in required_payloads, f"rebuild contract missing {payload}", errors)

    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("config", nargs="?", type=Path, default=DEFAULT_CONFIG)
    args = parser.parse_args()

    try:
        with args.config.open("r", encoding="utf-8") as handle:
            config = yaml.load(handle, Loader=UniqueKeyLoader)
    except (OSError, yaml.YAMLError) as exc:
        print(f"INVALID: {exc}", file=sys.stderr)
        return 1

    if not isinstance(config, dict):
        print("INVALID: configuration root must be a mapping", file=sys.stderr)
        return 1

    errors = validate(config)
    if errors:
        for error in errors:
            print(f"INVALID: {error}", file=sys.stderr)
        return 1

    print(f"VALID: {args.config}")
    print(f"sections={len(config)} capabilities={len(config['kamma']['native_tools']['capabilities'])}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
