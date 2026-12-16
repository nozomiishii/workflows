// remark-lint には自動修正機能がなく、標準の remark --output も太字を剥がす変換までは行わない。
// release-please が自動生成する `**scope:**` などの太字を AST 上で平文へ書き換え、no-strong の検査に通るようにする。
function walk(node) {
  if (!Array.isArray(node.children)) {
    return;
  }

  for (let i = 0; i < node.children.length; i += 1) {
    const child = node.children[i];
    walk(child);

    if (child.type === "strong" && Array.isArray(child.children)) {
      node.children.splice(i, 1, ...child.children);
      i += child.children.length - 1;
    }
  }
}

export default function unwrapStrong() {
  return (tree) => {
    walk(tree);
  };
}
