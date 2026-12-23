// Rebuilds the API section of a REST reference page from its OpenAPI (swagger 2.0) spec,
// as the swaggerv2doc directive of the old Sphinx guide did: the text before "## API {#api}"
// is kept, everything after it is generated. Run before the build so the page follows the spec.
// Usage: node tools/rest-api-md.mjs <spec.json> <page.md>
import { readFileSync, writeFileSync } from "node:fs";

const [specPath, pagePath] = process.argv.slice(2);
if (!specPath || !pagePath) {
  console.error("Usage: node tools/rest-api-md.mjs <spec.json> <page.md>");
  process.exit(1);
}

const API_HEADING = "## API {#api}";
const METHODS = ["get", "post", "put", "delete"];

const spec = JSON.parse(readFileSync(specPath, "utf8"));
const page = readFileSync(pagePath, "utf8");
const apiStart = page.indexOf(API_HEADING);
if (apiStart < 0) {
  console.error(`${pagePath}: "${API_HEADING}" not found`);
  process.exit(1);
}

// Text read as HTML or as a Vue interpolation by VitePress
const escapeText = (text) => String(text ?? "").trim().replace(/\s*\n\s*/g, " ")
  .replace(/</g, "&lt;").replace(/\{\{/g, "&#123;&#123;").replace(/\}\}/g, "&#125;&#125;");
const escapeCell = (text) => escapeText(text).replace(/\|/g, "\\|");

// The properties of a JSON body object as rows; an object property is followed by its own
// properties (prefix.name)
function propertyRows(schema, prefix, rows) {
  const required = new Set(schema.required || []);

  for (const [name, prop] of Object.entries(schema.properties || {})) {
    const fullName = prefix + name;
    rows.push({ name: fullName, in: "body", description: prop.description, type: prop.type || "object", required: required.has(name) });
    if (prop.properties) propertyRows(prop, `${fullName}.`, rows);
  }
}

// The parameters as table rows: the properties of a JSON body are listed one by one
function parameterRows(parameters) {
  const rows = [];

  for (const param of parameters) {
    const properties = param.in === "body" ? param.schema?.properties : null;

    if (properties && Object.keys(properties).length > 0) {
      propertyRows(param.schema, "", rows);
    } else {
      rows.push({ name: param.name, in: param.in, description: param.description, type: param.type || param.schema?.type || "object", required: param.required });
    }
  }

  return rows.map((row) => {
    const description = row.required ? `${row.description ? `${row.description} ` : ""}(required)` : row.description;
    return `| \`${row.name}\` | ${row.in} | ${escapeCell(description)} | ${row.type} |`;
  });
}

function operationSection(path, method, op) {
  const lines = [`### ${method.toUpperCase()} ${path}`, ""];

  if (op.summary) lines.push(`**${escapeText(op.summary)}**`, "");
  if (op.description) lines.push(`**Description:** ${escapeText(op.description)}`, "");
  // Lowest edition that can use the endpoint, and where it reads its data (live: memory, historical: ClickHouse)
  if (op["x-license"]) lines.push(`**License:** ${escapeText(op["x-license"])}`, "");
  if (op["x-data"]) lines.push(`**Data:** ${escapeText(op["x-data"])}`, "");
  if (op.consumes?.length) lines.push(`**Consumes:** ${op.consumes.map((c) => `\`${c}\``).join(", ")}`, "");
  if (op.produces?.length) lines.push(`**Produces:** ${op.produces.map((p) => `\`${p}\``).join(", ")}`, "");

  if (op.parameters?.length) {
    lines.push("**Parameters**", "", "| Name | Position | Description | Type |", "|---|---|---|---|", ...parameterRows(op.parameters), "");
  }

  const responses = Object.entries(op.responses || {}).map(([code, res]) => `\`${code}\` ${escapeText(res.description)}`);
  if (responses.length) lines.push("**Responses**", "", responses.join("; "), "");

  return lines.join("\n");
}

// Operations grouped by their first tag: the tags declared by the spec first, in its order,
// then the others as they appear
const groups = new Map((spec.tags || []).map((tag) => [tag.name, []]));
for (const [path, ops] of Object.entries(spec.paths || {})) {
  for (const method of METHODS) {
    const op = ops[method];
    if (!op) continue;
    const tag = op.tags?.find((t) => t) || "Other";
    if (!groups.has(tag)) groups.set(tag, []);
    groups.get(tag).push(operationSection(path, method, op));
  }
}

const api = [API_HEADING, ""];
for (const [tag, sections] of groups) {
  // The anchor of a declared tag is kept even without operations: links may point to it
  api.push(`<a id="${tag}"></a>`, "");
  if (sections.length) api.push(`## ${tag}`, "", ...sections);
}

writeFileSync(pagePath, page.slice(0, apiStart) + api.join("\n").trimEnd() + "\n");
console.log(`${pagePath}: ${[...groups.values()].reduce((n, s) => n + s.length, 0)} operations from ${specPath}`);
