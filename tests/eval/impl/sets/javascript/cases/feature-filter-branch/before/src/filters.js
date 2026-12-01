"use strict";

const STATUSES = ["open", "blocked", "done"];
const PRIORITIES = ["high", "normal", "low"];

/**
 * Parses one "field:value" condition of a task view. Throws on an unknown
 * field or value, so a mistyped condition is reported to the person who
 * writes it instead of quietly matching nothing.
 */
function parseFilter(text) {
  const sep = text.indexOf(":");
  if (sep < 0) {
    throw new Error(`a condition needs field:value: ${text}`);
  }
  const field = text.slice(0, sep);
  const value = text.slice(sep + 1);
  switch (field) {
    case "status":
      if (!STATUSES.includes(value)) {
        throw new Error(`unknown status: ${value}`);
      }
      return { field, value };
    case "owner":
      if (!/^[a-z][a-z0-9_]*$/.test(value)) {
        throw new Error(`not a user name: ${value}`);
      }
      return { field, value };
    default:
      throw new Error(`unknown field: ${field}`);
  }
}

/** Tasks that meet every condition, in their original order. */
function filterTasks(tasks, conditions) {
  return tasks.filter((task) => conditions.every((c) => task[c.field] === c.value));
}

/** Tasks sorted from high to low priority; equal priorities keep their order. */
function byPriority(tasks) {
  return [...tasks].sort((a, b) => PRIORITIES.indexOf(a.priority) - PRIORITIES.indexOf(b.priority));
}

module.exports = { parseFilter, filterTasks, byPriority };
