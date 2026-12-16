// release-please が生成する `**scope:**` などの太字ノードを平文へ展開する remark プラグイン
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
